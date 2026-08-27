# AGENTS.md

## Cursor Cloud specific instructions

### What this repo is
Sitp GPT (`yoursite.asia`) — static marketing site + 60+ tool pages + Node.js API server for AI tools, PayPal billing, sitemap/converter utilities, and OpenRouter-powered chat.

### Running the app (development)
```bash
npm install
cp .env.example .env   # set OPENROUTER_API_KEY for full AI
npm start
```

Open `http://localhost:3456` (homepage), `http://localhost:3456/tools/ai-prompt-generator` (tool), `http://localhost:3456/pricing.html` (pricing AI advisor).

Without `OPENROUTER_API_KEY`, AI endpoints return template fallbacks (not 404). All `/api/*` routes require the Node server — do not use `python3 -m http.server` alone for AI testing.

### Build / lint / test
No build or lint step. Test by:
1. `curl http://localhost:3456/api/health` — expect `{ ok: true, ai: true|false }`
2. `curl -X POST http://localhost:3456/api/ai/assistant -H 'Content-Type: application/json' -d '{"message":"hello"}'`
3. Browser: homepage chat widget, pricing OpenRouter advisor, any `/tools/*` AI tool

### Dependencies
Node.js 18+, `npm install` (express, multer, dotenv, nodemailer).

### Production restore
`scripts/aliyun-restore-tools.sh` — deploys server to `/opt/sitegpt` on Alibaba Cloud.
