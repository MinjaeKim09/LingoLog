"use strict";

const { createHash } = require("node:crypto");
const { getAppCheck } = require("firebase-admin/app-check");

function clientError(message, statusCode = 400) {
  const error = new Error(message);
  error.statusCode = statusCode;
  return error;
}

async function verifyAppAttestation(req, expectedAppId, verifyToken = (token) => getAppCheck().verifyToken(token)) {
  const token = typeof req.get === "function" ? req.get("X-Firebase-AppCheck") : undefined;
  if (!token || !token.trim()) {
    throw clientError("A valid app attestation is required.", 401);
  }

  try {
    const decodedToken = await verifyToken(token);
    if (decodedToken.appId !== expectedAppId) {
      throw clientError("A valid app attestation is required.", 401);
    }
    // Express may derive req.ip from untrusted forwarding headers. Use only
    // signed token data and omit the signature, which can have alternate encodings.
    return createHash("sha256").update(token.slice(0, token.lastIndexOf("."))).digest("hex");
  } catch (error) {
    if (error.statusCode) {
      throw error;
    }
    throw clientError("A valid app attestation is required.", 401);
  }
}

module.exports = { verifyAppAttestation };
