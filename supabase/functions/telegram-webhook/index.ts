// PULSE MARKET Telegram webhook starter.
// Required Supabase Function secrets:
// TELEGRAM_BOT_TOKEN, TELEGRAM_WEBHOOK_SECRET, MINI_APP_URL
// Do not commit real secrets to this repository.

const TELEGRAM_API = "https://api.telegram.org";

Deno.serve(async (req: Request) => {
  if (req.method !== "POST") {
    return new Response("Method Not Allowed", { status: 405 });
  }

  const expectedSecret = Deno.env.get("TELEGRAM_WEBHOOK_SECRET");
  const suppliedSecret = req.headers.get("x-telegram-bot-api-secret-token");
  if (!expectedSecret || suppliedSecret !== expectedSecret) {
    return new Response("Unauthorized", { status: 401 });
  }

  const token = Deno.env.get("TELEGRAM_BOT_TOKEN");
  const appUrl = Deno.env.get("MINI_APP_URL");
  if (!token || !appUrl) {
    return new Response("Server configuration incomplete", { status: 500 });
  }

  let update: any;
  try {
    update = await req.json();
  } catch {
    return new Response("Bad Request", { status: 400 });
  }

  const message = update?.message;
  const chatId = message?.chat?.id;
  const text = typeof message?.text === "string" ? message.text.trim() : "";

  if (!chatId || !text) {
    return Response.json({ ok: true });
  }

  const firstName =
    typeof message?.from?.first_name === "string"
      ? message.from.first_name
      : "друг";

  let replyText =
    `Привет, ${firstName}! Это PULSE MARKET — цифровой магазин. Каталог скоро откроется.`;
  let replyMarkup: Record<string, unknown> | undefined;

  if (text === "/start" || text === "/shop") {
    replyMarkup = {
      inline_keyboard: [[
        { text: "Открыть PULSE MARKET", web_app: { url: appUrl } },
      ]],
    };
  } else if (text === "/help") {
    replyText = "Нажми /shop, чтобы открыть магазин. Если нужна помощь с заказом — поддержка будет добавлена перед запуском.";
  } else {
    replyText = "Используй /shop, чтобы открыть PULSE MARKET.";
  }

  const telegramResponse = await fetch(`${TELEGRAM_API}/bot${token}/sendMessage`, {
    method: "POST",
    headers: { "content-type": "application/json" },
    body: JSON.stringify({
      chat_id: chatId,
      text: replyText,
      ...(replyMarkup ? { reply_markup: replyMarkup } : {}),
    }),
  });

  if (!telegramResponse.ok) {
    // Avoid returning bot token or Telegram's raw response to callers.
    return new Response("Telegram API request failed", { status: 502 });
  }

  return Response.json({ ok: true });
});
