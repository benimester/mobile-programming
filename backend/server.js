// Our own small backend between the app and Groq (slides 43–44):
// Flutter → this server (holds the key, checks input, limits requests) → Groq.
// Built-in node:http only, so there is nothing to learn besides Node itself.

import { createServer } from 'node:http';
import {
  AiUnavailableError,
  InvalidAiResponseError,
  generateMealPlan,
  validateRequest,
} from './mealPlan.js';

const PORT = Number(process.env.PORT ?? 8787);
const DAILY_LIMIT = Number(process.env.DAILY_LIMIT ?? 20);
const MAX_BODY_BYTES = 10 * 1024;

// ---------------------------------------------------------------------------
// Rate limit (slide 53): every request costs money, so each IP gets
// DAILY_LIMIT generations per calendar day. In memory, so it resets on
// restart; a real service would use a shared store (e.g. Redis) and per-user auth.
// ---------------------------------------------------------------------------

const usage = new Map(); // ip -> { date, count }

function isRateLimited(ip) {
  const today = new Date().toISOString().slice(0, 10);
  const entry = usage.get(ip);
  if (!entry || entry.date !== today) {
    usage.set(ip, { date: today, count: 1 });
    return false;
  }
  entry.count++;
  return entry.count > DAILY_LIMIT;
}

// ---------------------------------------------------------------------------
// HTTP
// ---------------------------------------------------------------------------

function sendJson(res, status, body) {
  res.writeHead(status, { 'content-type': 'application/json' });
  res.end(JSON.stringify(body));
}

/** Reads the request body as JSON. Returns undefined if too big or not JSON. */
async function readJson(req) {
  let size = 0;
  const chunks = [];
  for await (const chunk of req) {
    size += chunk.length;
    if (size > MAX_BODY_BYTES) return undefined;
    chunks.push(chunk);
  }
  try {
    return JSON.parse(Buffer.concat(chunks).toString('utf8'));
  } catch {
    return undefined;
  }
}

async function handleMealPlan(req, res) {
  const preferences = validateRequest(await readJson(req));
  if (!preferences) return sendJson(res, 400, { error: 'invalid_request' });

  if (isRateLimited(req.socket.remoteAddress)) {
    return sendJson(res, 429, { error: 'rate_limited' });
  }

  try {
    const plan = await generateMealPlan(preferences);
    return sendJson(res, 200, plan);
  } catch (error) {
    // Never send Groq's raw error (or anything about the key) to the client.
    if (error instanceof InvalidAiResponseError) {
      return sendJson(res, 502, { error: 'invalid_ai_response' });
    }
    if (!(error instanceof AiUnavailableError)) console.error(error);
    return sendJson(res, 502, { error: 'ai_unavailable' });
  }
}

const server = createServer((req, res) => {
  console.log(`${req.method} ${req.url}`);
  if (req.method === 'POST' && req.url === '/meal-plan') {
    handleMealPlan(req, res).catch((error) => {
      console.error(error); // e.g. the client aborted the upload
      if (!res.headersSent) sendJson(res, 500, { error: 'internal_error' });
    });
  } else {
    sendJson(res, 404, { error: 'not_found' });
  }
});

server.listen(PORT, () => {
  console.log(`Meal plan backend on http://localhost:${PORT}`);
});
