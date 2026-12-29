<div align="center">

<img src="bot-icon.png" width="120" alt="Link Feed icon">

# Link Feed

**Send a link to your Telegram bot. Read it later in your own clean feed.**

![Cloudflare Workers](https://img.shields.io/badge/Cloudflare-Workers-F38020?logo=cloudflare&logoColor=white)
![D1](https://img.shields.io/badge/database-D1%20(SQLite)-0b5c56)
![Telegram](https://img.shields.io/badge/Telegram-Bot-26A5E4?logo=telegram&logoColor=white)
![No dependencies](https://img.shields.io/badge/runtime%20dependencies-0-brightgreen)

[Features](#-features) • [Setup](#-setup) • [Local development](#-local-development) • [Troubleshooting](#-troubleshooting)

![Screenshot](screenshot.png)
</div>

---

## ✨ Features

- 📥 **Share to save**: send a link to the bot and get a 👍 back
- 🧹 **Clean URLs**: redirects are unwrapped and tracking parameters removed
- 🖼️ **Preview cards** built from Open Graph data
- ⭐ **Favorites, read status and tags**
- 🔎 **Full-text search** with prefix matching
- 🗑️ **Self-cleaning**: read links expire after a week, favorites stay
- 🌗 **Light and dark themes**, personal use on the Cloudflare free plan

## 🧭 How it works

```mermaid
flowchart LR
    A[You] -->|share a link| B[Telegram bot]
    B -->|webhook| C[Cloudflare Worker]
    C <--> D[(D1)]
    C -->|web feed| A
    E[Daily cron] --> C
```

## 🚀 Setup

**You need:** [Node.js](https://nodejs.org) LTS, a [Cloudflare](https://dash.cloudflare.com/sign-up) account and Telegram. Commands are for PowerShell; run them in the project folder.

### Where to get the values

| Value | Source |
|---|---|
| `BOT_TOKEN` | @BotFather, `/newbot` |
| `CHAT_ID` | `getUpdates`, see step 1 |
| `WEBHOOK_SECRET` | make up a long string of Latin letters and digits |
| `FEED_PASSWORD` | make up a password (Latin characters) |
| `database_id` | output of `wrangler d1 create` or `wrangler d1 list` |
| Worker URL | output of `wrangler deploy` |

### 1. Create the bot

Run `/newbot` in @BotFather, save the token and send your new bot any message. Then get your chat `id`:

```powershell
(Invoke-RestMethod "https://api.telegram.org/bot<BOT_TOKEN>/getUpdates").result.message.chat
```

If a webhook is already set, open `https://api.telegram.org/bot<BOT_TOKEN>/deleteWebhook` first.

Optional: use `/setuserpic` and send `bot-icon.png` as a photo.

### 2. Create the database

```powershell
npm init -y
npm i -D wrangler
npx wrangler login
npx wrangler d1 create links
```

Paste the `database_id` into `wrangler.toml`, then create the tables (the order matters):

```powershell
npx wrangler d1 execute links --remote --file=schema.sql
npx wrangler d1 execute links --remote --file=search-tags.sql
```

### 3. Deploy and add secrets

```powershell
npx wrangler deploy
npx wrangler secret put BOT_TOKEN
npx wrangler secret put CHAT_ID
npx wrangler secret put WEBHOOK_SECRET
npx wrangler secret put FEED_PASSWORD
```

### 4. Connect the webhook

```powershell
Invoke-RestMethod -Method Post -Uri "https://api.telegram.org/bot<BOT_TOKEN>/setWebhook" -Body @{
    url             = "<WORKER_URL>/telegram"
    secret_token    = "<WEBHOOK_SECRET>"
    allowed_updates = '["message"]'
}
```

### 5. Try it

Send the bot a link, then open the Worker URL. Login is `me`, password is your `FEED_PASSWORD`.

## 💻 Local development

Create `.dev.vars` (already listed in `.gitignore`):

```ini
BOT_TOKEN=...
CHAT_ID=...
WEBHOOK_SECRET=localsecret
FEED_PASSWORD=localpass
```

```powershell
npx wrangler d1 execute links --local --file=schema.sql
npx wrangler d1 execute links --local --file=search-tags.sql
npx wrangler dev --test-scheduled
```

The feed is at <http://localhost:8787> and uses a separate local database.

<details>
<summary><b>Add a test link locally</b></summary>

Telegram cannot reach localhost, so send the request yourself (replace `123456` with your `CHAT_ID`):

```powershell
$body = '{"message":{"message_id":1,"chat":{"id":123456},"text":"https://example.com","entities":[{"type":"url","offset":0,"length":19}]}}'
Invoke-RestMethod -Method Post -Uri "http://localhost:8787/telegram" -Headers @{ "X-Telegram-Bot-Api-Secret-Token" = "localsecret" } -ContentType "application/json" -Body $body
```

To run the cleanup job, open <http://localhost:8787/__scheduled>.

</details>

## 🔧 Troubleshooting

| Symptom | Check |
|---|---|
| No 👍 reaction | `npx wrangler tail` and `getWebhookInfo` |
| `403` in the log | `WEBHOOK_SECRET` matches `secret_token` |
| Bot is silent, no errors | `CHAT_ID` is correct |
| `no such table` | SQL files were run with `--remote` |
| Cannot sign in | login is `me`, `FEED_PASSWORD` is set |
| Message not deleted | `BOT_TOKEN` is set, message is under 48 hours old |

## 📁 Project structure

```
├── index.js          # webhook, web feed, cleanup job
├── schema.sql        # links table
├── search-tags.sql   # tags and full-text search
├── wrangler.toml     # Worker configuration
├── bot-icon.png      # bot avatar
└── PROMPT.md         # prompt to recreate the project with AI
```

## 📝 Notes

- Read links are deleted after 7–8 days. The job runs at 03:00 UTC.
- The feed shows up to 100 links; use search or tags to find older ones.
- Times are shown in the `Europe/Kyiv` time zone.
