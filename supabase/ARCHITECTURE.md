# PULSE MARKET — backend plan

## Current state
The repository contains a frontend-only MVP. No Telegram bot, payment processing, supplier integration, database, or live order fulfilment is active yet.

## Target architecture
- **Mini App:** static frontend hosted over HTTPS; Telegram Web Apps SDK.
- **Bot:** a new dedicated Telegram bot for PULSE MARKET (never reuse the PULSE SOUND STORE bot).
- **Backend:** Supabase Edge Functions. All trust decisions happen server-side.
- **Database:** a separate Supabase project dedicated to PULSE MARKET.
- **Payments:** Telegram Stars invoices using currency `XTR`; verify `pre_checkout_query` and `successful_payment` on the server. Never mark an order paid based on a client callback.
- **Fulfilment:** manual fulfilment first; automatic delivery only for suppliers/products whose delivery and refund rules have been verified.
- **Admin:** Telegram ID allowlist and role records checked server-side on every privileged operation.

## Security rules
1. Validate Telegram Mini App `initData` on the backend using the bot token and reject stale/invalid data.
2. Keep bot tokens, Supabase service-role keys, supplier credentials, and encryption keys in server-side secrets only.
3. Do not expose order, payment-event, or admin tables to browser clients.
4. Keep public catalog reads read-only and restrict them to active products/categories.
5. Use idempotency keys and unique Telegram update/payment charge IDs to prevent duplicate order/payment processing.
6. Recalculate prices and totals from the database on the server; never trust browser-submitted prices.
7. Store only encrypted delivery payloads for automatic fulfilment; never commit stock codes or credentials to Git.
8. Log payment events without storing unnecessary personal data.

## Database blueprint
See [schema.sql](./schema.sql). It is a blueprint for a **new, separate** Supabase project and must not be run against any existing PULSE SOUND database.

## Implementation sequence
1. Create a separate Supabase project for PULSE MARKET.
2. Apply and verify the database schema.
3. Create a new Telegram bot in BotFather; provide its username/link only in chat. Add its token directly to server-side secrets, never to GitHub or chat.
4. Deploy and test Edge Functions for catalog, order creation, invoice creation, Telegram webhook, and admin actions.
5. Test Stars payments in a controlled environment and verify webhook idempotency/refund handling.
6. Publish the Mini App over HTTPS and configure its URL in the new bot.
7. Add suppliers and real product SKUs only after their legality, availability, pricing, and refund terms are confirmed.

## Important payment boundary
Telegram Stars are the payment method for digital goods sold inside Telegram. The Mini App must not offer card/TON checkout as a substitute for Stars for these in-Telegram digital purchases. Do not advertise products as available until the supply path is confirmed.
