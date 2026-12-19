"use strict";

const test = require("node:test");
const assert = require("node:assert/strict");
const {
  MAX_TEXT_CODE_POINTS,
  mapGoogleLanguages,
  translateWithGoogle,
  translationFromGoogleResponse,
  validateTranslationRequest,
} = require("../translation");
const { verifyAppAttestation } = require("../app-check");

test("rate-limit identity uses verified token claims and ignores spoofable addresses", async () => {
  const request = (ip, token) => ({ ip, get: (header) => header === "X-Firebase-AppCheck" ? token : ip });
  const verifier = async () => ({ appId: "test-app" });
  const key = await verifyAppAttestation(request("198.51.100.1", "header.claims.signature"), "test-app", verifier);
  assert.match(key, /^[0-9a-f]{64}$/);
  assert.equal(await verifyAppAttestation(request("198.51.100.2", "header.claims.alternate"), "test-app", verifier), key);
  assert.notEqual(await verifyAppAttestation(request("198.51.100.1", "header.other.signature"), "test-app", verifier), key);
  await assert.rejects(verifyAppAttestation(request("198.51.100.1", "header.claims.signature"), "other-app", verifier), { statusCode: 401 });
});

test("validates a plain-text translation request", () => {
  assert.deepEqual(
    validateTranslationRequest({
      text: "  hello  ",
      sourceLanguage: "en",
      targetLanguage: "ko",
    }),
    { text: "  hello  ", sourceLanguage: "en", targetLanguage: "ko" }
  );
});

test("rejects empty, oversized, and malformed translation requests", () => {
  assert.throws(() => validateTranslationRequest({ text: "", sourceLanguage: "en", targetLanguage: "ko" }));
  assert.throws(() =>
    validateTranslationRequest({
      text: "a".repeat(MAX_TEXT_CODE_POINTS + 1),
      sourceLanguage: "en",
      targetLanguage: "ko",
    })
  );
  assert.throws(() =>
    validateTranslationRequest({ text: "hello", sourceLanguage: "english", targetLanguage: "ko" })
  );
});

test("maps, de-duplicates, and sorts Google language records", () => {
  assert.deepEqual(
    mapGoogleLanguages({
      data: {
        languages: [
          { language: "ko", name: "Korean" },
          { language: "en", name: "English" },
          { language: "EN", name: "English duplicate" },
        ],
      },
    }),
    [
      { code: "EN", name: "English duplicate" },
      { code: "ko", name: "Korean" },
    ]
  );
});

test("extracts the translated text from Google responses", () => {
  assert.equal(
    translationFromGoogleResponse({
      data: { translations: [{ translatedText: "hola" }] },
    }),
    "hola"
  );
});

test("distinguishes a daily translation quota failure from an authorization error", async (t) => {
  const request = { text: "hello", sourceLanguage: "en", targetLanguage: "ko" };
  const fetch = t.mock.method(globalThis, "fetch", async () => globalThis.Response.json(
    { error: { errors: [{ reason: "dailyLimitExceeded" }] } }, { status: 403 },
  ));
  await assert.rejects(translateWithGoogle("test-key", request), { statusCode: 429, message: /daily limit.*tomorrow/ });

  fetch.mock.mockImplementation(async () => globalThis.Response.json(
    { error: { message: "Provider credential details", errors: [{ reason: "forbidden" }] } }, { status: 403 },
  ));
  await assert.rejects(translateWithGoogle("test-key", request), { statusCode: 502, message: "Cloud Translation request failed with HTTP 403." });
});
