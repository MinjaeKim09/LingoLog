"use strict";

const assert = require("node:assert/strict");
const test = require("node:test");
const { buildPrompt, validateStoryRequest, validateStoryResponse } = require("../story");
const { generateStoryWithGroq } = require("../groq-stories");

const validRequest = {
  storyConsentVersion: "groq-v1",
  subscriptionJWS: "signed-transaction",
  languageCode: "ko",
  languageName: "Korean",
  words: [
    { word: "안녕", translation: "hello" },
    { word: "친구", translation: "friend" },
    { word: "학교", translation: "school" },
  ],
};

const validStory = {
  title: "A day at school",
  story: "A short story.",
  questions: Array.from({ length: 4 }, (_, correctIndex) => ({
    question: "Question?",
    options: ["A", "B", "C", "D"],
    correctIndex,
  })),
};

test("validates and bounds a story generation request", () => {
  const request = validateStoryRequest(validRequest);
  assert.equal(request.words.length, 3);
  assert.equal(request.languageCode, "ko");
  assert.throws(() => validateStoryRequest({ ...validRequest, languageCode: "not a code" }));
  assert.throws(() => validateStoryRequest({ ...validRequest, words: validRequest.words.slice(0, 2) }));
});

test("requires fresh provider consent", () => {
  assert.throws(() => validateStoryRequest({ ...validRequest, storyConsentVersion: undefined }), { statusCode: 409 });
  assert.throws(() => validateStoryRequest({ ...validRequest, storyConsentVersion: "gemini-v1" }), { statusCode: 409 });
});

test("accepts only complete, safe story responses", () => {
  assert.equal(validateStoryResponse(validStory).questions.length, 4);
  assert.throws(() => validateStoryResponse({ ...validStory, questions: validStory.questions.slice(0, 3) }));
  assert.throws(() => validateStoryResponse({ ...validStory, questions: [{ question: "Bad", options: [], correctIndex: 0 }] }));
});

test("describes vocabulary as terms in the requested story language", () => {
  const prompt = buildPrompt(validRequest);
  assert.match(prompt, /term in Korean/);
  assert.match(prompt, /안녕 \(hello\)/);
});

function completion(value) {
  return globalThis.Response.json({ choices: [{ finish_reason: "stop", message: { content: JSON.stringify(value) } }] });
}

test("generates and screens a story without sending the Apple transaction", async (t) => {
  const requests = [];
  t.mock.method(globalThis, "fetch", async (url, options) => {
    assert.equal(url, "https://api.groq.com/openai/v1/chat/completions");
    assert.equal(options.headers.Authorization, "Bearer test-key");
    assert.ok(!options.body.includes(validRequest.subscriptionJWS));
    const body = JSON.parse(options.body);
    requests.push(body);
    return completion(requests.length === 1 ? validStory : { safe: true });
  });
  assert.deepEqual(await generateStoryWithGroq("test-key", validRequest), validStory);
  assert.deepEqual(requests.map(({ model }) => model), ["openai/gpt-oss-20b", "openai/gpt-oss-20b"]);
  assert.equal(requests[1].response_format.json_schema.name, "daily_story_safety");
  assert.equal(requests[0].response_format.json_schema.strict, true);
  assert.deepEqual(JSON.parse(requests[1].messages[1].content), validStory);
});

test("does not deliver a story when moderation rejects it or the spend cap blocks API access", async (t) => {
  const fetch = t.mock.method(globalThis, "fetch", async (_url, options) => {
    const { response_format: format } = JSON.parse(options.body);
    return completion(format.json_schema.name === "daily_story_safety" ? { safe: false } : validStory);
  });
  await assert.rejects(generateStoryWithGroq("test-key", validRequest), { statusCode: 422 });

  fetch.mock.mockImplementation(async () => globalThis.Response.json({ error: { code: "blocked_api_access" } }, { status: 400 }));
  await assert.rejects(generateStoryWithGroq("test-key", validRequest), { statusCode: 429 });
});
