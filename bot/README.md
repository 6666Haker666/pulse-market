# PULSE MARKET Telegram bot

Bot username: [@PulseMarketStoreBot](https://t.me/PulseMarketStoreBot)

This repository contains the Mini App frontend and the first webhook handler. The handler is a starter only: it responds to /start, /shop, and /help, and opens the Mini App using a Telegram Web App button.

## Required server secrets

Set these as Supabase Edge Function secrets. Never put real values in GitHub or browser code.

- `TELEGRAM_BOT_TOKEN` — token from BotFather.
- `TELEGRAM_WEBHOOK_SECRET` — a long random secret used to authenticate Telegram webhook requests.
- `MINI_APP_URL` — the final HTTPS URL of the published Mini App.

## Before deployment

1. Publish the frontend and confirm its HTTPS URL.
2. Create a separate Supabase project for PULSE MARKET. Do not reuse the PULSE SOUND STORE project.
3. Deploy `supabase/functions/telegram-webhook` with JWT verification disabled for the webhook endpoint, while keeping the Telegram secret-header check enabled in the function.
4. Add the three secrets above in Supabase Edge Function secrets.
5. Register the webhook with Telegram using the function URL and the same webhook secret.
6. Test /start and /shop in Telegram.

## Not enabled yet

Telegram Stars invoices, payment verification, order persistence, product delivery, refunds, and admin controls are not implemented in this starter. Do not accept real payments until those server-side flows are implemented and tested.
