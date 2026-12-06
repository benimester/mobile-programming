# Meal plan backend

A tiny Node server between the app and Groq. It exists so the **Groq API key
never ships in the app** (anything inside an app can be extracted):

```text
Flutter app ──POST /meal-plan──▶ this server ──▶ Groq chat completions
                                  (key, input check,
                                   rate limit, output check)
```

- `server.js` – HTTP (built-in `node:http`), body size limit, per-IP daily rate limit.
- `mealPlan.js` – input validation, prompt, Groq call (strict JSON schema),
  output validation with the same rules as the app's `MealPlanValidator`.

The only dependency is Groq's official client, `groq-sdk`.

## Run

Needs Node 20.6+ (for `--env-file`).

```sh
cd backend && npm install
cp .env.example .env                 # then paste the Groq key into .env
npm start
```

`.env` is git-ignored. Never commit the key, log it, or put it in the Flutter app.

| Variable | Default | Meaning |
| --- | --- | --- |
| `GROQ_API_KEY` | – (required) | from https://console.groq.com/keys |
| `GROQ_MODEL` | `openai/gpt-oss-20b` | must support strict structured outputs |
| `PORT` | `8787` | |
| `DAILY_LIMIT` | `20` | generations per IP per day |

## Try it

```sh
curl -s localhost:8787/meal-plan -H 'content-type: application/json' \
  -d '{"diet":"vegan","days":3,"meals_per_day":3,"excluded_ingredients":["tofu"]}'
```

Then run the app against it:

```sh
# iOS simulator
flutter run -d <simulator> --dart-define=AI_BACKEND_URL=http://localhost:8787
# Android emulator (10.0.2.2 = the host machine)
flutter run -d <emulator> --dart-define=AI_BACKEND_URL=http://10.0.2.2:8787
```

## API

`POST /meal-plan`, JSON body (max 10 KB):

```json
{ "diet": "vegetarian", "days": 3, "meals_per_day": 3, "excluded_ingredients": ["mushroom"] }
```

| Status | Body | When |
| --- | --- | --- |
| 200 | the plan (`{"days":[…]}`) | valid plan |
| 400 | `{"error":"invalid_request"}` | diet not regular/vegetarian/vegan, days not 1/3/7, meals not 2/3, more than 10 exclusions, or an exclusion that isn't 1–30 letters/spaces/hyphens |
| 429 | `{"error":"rate_limited"}` | over `DAILY_LIMIT` today |
| 502 | `{"error":"invalid_ai_response"}` | Groq answered twice with a plan that breaks the rules (one retry only: each call costs money) |
| 502 | `{"error":"ai_unavailable"}` | Groq error, timeout or unreachable |

Details are logged on the server with `console.error`; the client never sees
Groq's raw error.
