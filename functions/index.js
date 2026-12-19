"use strict";

const { createHash } = require("node:crypto");
const admin = require("firebase-admin");
const { FieldValue } = require("firebase-admin/firestore");
const { onRequest } = require("firebase-functions/v2/https");
const { defineSecret, defineString } = require("firebase-functions/params");
const { SignedDataVerifier } = require("@apple/app-store-server-library");
const { verifyAppAttestation } = require("./app-check");
const { clientError, validateStoryRequest } = require("./story");
const { generateStoryWithGroq } = require("./groq-stories");
const { fetchSupportedLanguages, translateWithGoogle, validateTranslationRequest } = require("./translation");
const { getDailyStory } = require("./daily-story");
const { verifySubscriptionTransaction, PRODUCT_ID } = require("./subscription");

admin.initializeApp();

const GROQ_API_KEY = defineSecret("GROQ_API_KEY");
const APPLE_ROOT_CERT_BASE64 = defineSecret("APPLE_ROOT_CERT_BASE64");
const GOOGLE_TRANSLATE_API_KEY = defineSecret("GOOGLE_TRANSLATE_API_KEY");
const IOS_APP_ID = defineString("IOS_APP_ID");
const BUNDLE_ID = defineString("BUNDLE_ID", { default: "mkim.LingoLog" });
const APPLE_APP_ID = defineString("APPLE_APP_ID", { default: "" });
const APP_STORE_ENVIRONMENT = defineString("APP_STORE_ENVIRONMENT", { default: "Production" });
const DEV_SKIP_APPLE_VERIFICATION = defineString("DEV_SKIP_APPLE_VERIFICATION", { default: "false" });

const DAILY_STORIES_PRODUCT_ID = PRODUCT_ID;
const TRANSLATION_RATE_LIMIT = 60;
const TRANSLATION_RATE_WINDOW_MS = 60 * 1000;
const LANGUAGE_CACHE_TTL_MS = 24 * 60 * 60 * 1000;
let cachedGoogleLanguages = null;
let cachedGoogleLanguagesExpiresAt = 0;

// Older builds point here and disclose Gemini. Direct them to the new build
// before accepting any vocabulary or Apple transaction.
exports.generateDailyStory = onRequest({ cors: false }, (_req, res) => {
  res.status(410).json({ error: "Update LingoLog to use Daily Stories with the new provider." });
});

exports.generateDailyStoryV2 = onRequest({ cors: false, secrets: [GROQ_API_KEY, APPLE_ROOT_CERT_BASE64], timeoutSeconds: 60, memory: "512MiB" }, async (req, res) => {
  if (req.method !== "POST") {
    res.status(405).json({ error: "Use POST to generate a story." });
    return;
  }
  try {
    await verifyAppAttestation(req, IOS_APP_ID.value());
    const payload = validateStoryRequest(req.body);
    const transaction = await verifySubscription(payload.subscriptionJWS);
    const story = await getDailyStory({
      db: admin.firestore(),
      originalTransactionId: transaction.originalTransactionId,
      payload,
      generateStory: (input) => generateStoryWithGroq(GROQ_API_KEY.value(), input),
      serverTimestamp: () => FieldValue.serverTimestamp(),
    });
    res.status(200).json(story);
  } catch (error) {
    if (!error.statusCode || error.statusCode >= 500) console.error("Daily story request failed", error);
    res.status(error.statusCode || 500).json({ error: error.statusCode && error.statusCode < 500 ? error.message : "Story generation failed. Please try again later." });
  }
});

exports.translation = onRequest({ cors: false, secrets: [GOOGLE_TRANSLATE_API_KEY], timeoutSeconds: 20, memory: "256MiB" }, async (req, res) => {
  try {
    if (req.method !== "GET" && req.method !== "POST") {
      res.status(405).json({ error: "Use GET for languages or POST for translation." });
      return;
    }
    const attestationKey = await verifyAppAttestation(req, IOS_APP_ID.value());
    await reserveTranslationRateLimit(attestationKey);
    if (req.method === "GET") {
      res.status(200).json({ languages: await supportedGoogleLanguages() });
      return;
    }
    const payload = validateTranslationRequest(req.body);
    const supportedCodes = new Map((await supportedGoogleLanguages()).map((language) => [language.code.toLowerCase(), language.code]));
    const sourceLanguage = supportedCodes.get(payload.sourceLanguage.toLowerCase());
    const targetLanguage = supportedCodes.get(payload.targetLanguage.toLowerCase());
    if (!sourceLanguage || !targetLanguage) throw clientError("The selected language is not supported.");
    if (sourceLanguage === targetLanguage) {
      res.status(200).json({ translatedText: payload.text });
      return;
    }
    res.status(200).json({ translatedText: await translateWithGoogle(GOOGLE_TRANSLATE_API_KEY.value(), { ...payload, sourceLanguage, targetLanguage }) });
  } catch (error) {
    if (!error.statusCode || error.statusCode >= 500) console.error("Translation request failed", error);
    res.status(error.statusCode || 500).json({ error: error.statusCode && error.statusCode < 500 ? error.message : "Translation is temporarily unavailable. Please try again later." });
  }
});

async function reserveTranslationRateLimit(attestationKey) {
  const ref = admin.firestore().collection("translationRateLimits").doc(attestationKey);
  const now = Date.now();
  await admin.firestore().runTransaction(async (transaction) => {
    const current = (await transaction.get(ref)).data();
    const startedAt = Number(current && current.windowStartedAt) || now;
    const currentWindow = now - startedAt < TRANSLATION_RATE_WINDOW_MS;
    const count = currentWindow ? Number(current && current.count) || 0 : 0;
    if (count >= TRANSLATION_RATE_LIMIT) throw clientError("Too many translation requests. Please try again shortly.", 429);
    transaction.set(ref, {
      count: count + 1,
      windowStartedAt: currentWindow ? startedAt : now,
      updatedAt: FieldValue.serverTimestamp(),
    }, { merge: true });
  });
}

async function supportedGoogleLanguages() {
  if (cachedGoogleLanguages && Date.now() < cachedGoogleLanguagesExpiresAt) return cachedGoogleLanguages;
  cachedGoogleLanguages = await fetchSupportedLanguages(GOOGLE_TRANSLATE_API_KEY.value());
  cachedGoogleLanguagesExpiresAt = Date.now() + LANGUAGE_CACHE_TTL_MS;
  return cachedGoogleLanguages;
}

async function verifySubscription(subscriptionJWS) {
  if (DEV_SKIP_APPLE_VERIFICATION.value() === "true") {
    if (process.env.FUNCTIONS_EMULATOR !== "true") throw new Error("Apple verification bypass is restricted to local emulators.");
    return { originalTransactionId: `dev-${createHash("sha256").update(subscriptionJWS).digest("hex")}`, productId: DAILY_STORIES_PRODUCT_ID };
  }
  const appAppleId = APPLE_APP_ID.value() ? Number(APPLE_APP_ID.value()) : undefined;
  const rootCert = Buffer.from(APPLE_ROOT_CERT_BASE64.value(), "base64");
  return verifySubscriptionTransaction(subscriptionJWS, {
    environment: APP_STORE_ENVIRONMENT.value(),
    makeVerifier: (environment) => new SignedDataVerifier([rootCert], true, environment, BUNDLE_ID.value(), appAppleId),
  });
}
