const http = require("node:http");
const fs = require("node:fs");
const path = require("node:path");

const STRIPE_SECRET_KEY = process.env.STRIPE_SECRET_KEY;
if (!STRIPE_SECRET_KEY) {
  console.error("Задайте змінну середовища STRIPE_SECRET_KEY");
  process.exit(1);
}
const STRIPE_API_URL = "https://api.stripe.com/v1";
const donations = [];

async function stripeRequest(method, endpoint, params) {
  const headers = {
    Authorization: "Bearer " + STRIPE_SECRET_KEY,
    Accept: "application/json",
  };

  let body;
  if (params) {
    headers["Content-Type"] = "application/x-www-form-urlencoded";
    body = new URLSearchParams(params).toString();
  }

  const response = await fetch(STRIPE_API_URL + endpoint, { method, headers, body });
  const data = await response.json();
  if (!response.ok) {
    const message = data.error?.message || `Stripe HTTP ${response.status}`;
    const error = new Error(message);
    error.statusCode = 502;
    throw error;
  }
  return data;
}

const server = http.createServer((req, res) => {
  if (req.method === "GET" && (req.url === "/" || req.url.startsWith("/?"))) {
    const html = fs.readFileSync(path.join(__dirname, "index.html"), "utf-8");
    res.writeHead(200, { "Content-Type": "text/html; charset=utf-8" });
    return res.end(html);
  }

  if (req.method === "POST" && req.url === "/api/create-donation") {
    let body = "";
    req.on("data", (chunk) => (body += chunk));
    req.on("end", async () => {
      try {
        const { donorName, fundGoal, amount, currency } = JSON.parse(body);
        const orderId = "ZSU-" + Date.now();

        const sessionParams = {
          "mode": "payment",
          "line_items[0][quantity]": "1",
          "line_items[0][price_data][currency]": (currency || "UAH").toLowerCase(),
          "line_items[0][price_data][unit_amount]": String(Math.round(Number(amount) * 100)),
          "line_items[0][price_data][product_data][name]": `Донат на ЗСУ: ${fundGoal}`,
          "line_items[0][price_data][product_data][description]": `Від: ${donorName || "Благодійника"}`,
          "success_url": `http://localhost:3000/?session_id={CHECKOUT_SESSION_ID}&order_id=${orderId}`,
          "cancel_url": `http://localhost:3000/?order_id=${orderId}&cancelled=1`,
          "metadata[order_id]": orderId,
          "metadata[donorName]": donorName || "Благодійник",
          "metadata[fundGoal]": fundGoal,
        };

        const session = await stripeRequest("POST", "/checkout/sessions", sessionParams);

        const record = {
          order_id: orderId,
          session_id: session.id,
          donorName: donorName || "Благодійник",
          fundGoal,
          amount: Number(amount),
          currency: (currency || "UAH").toUpperCase(),
          status: "created",
          checkoutUrl: session.url,
          createdAt: new Date().toLocaleTimeString("uk-UA"),
        };
        donations.unshift(record);

        console.log("[1] Створено Stripe Checkout Session:", orderId);
        console.log("    Session ID:", session.id);
        console.log("    Checkout URL:", session.url);

        res.writeHead(200, { "Content-Type": "application/json; charset=utf-8" });
        res.end(JSON.stringify(record));
      } catch (err) {
        const statusCode = err.statusCode || (err instanceof SyntaxError ? 400 : 502);
        res.writeHead(statusCode, { "Content-Type": "application/json; charset=utf-8" });
        res.end(JSON.stringify({ error: err.message }));
      }
    });
    return;
  }

  if (req.method === "POST" && req.url === "/api/check-status") {
    let body = "";
    req.on("data", (chunk) => (body += chunk));
    req.on("end", async () => {
      try {
        const { order_id, session_id } = JSON.parse(body);
        const item = donations.find((d) => d.order_id === order_id || d.session_id === session_id);

        if (!item) {
          throw new Error("Замовлення не знайдено");
        }

        const session = await stripeRequest("GET", `/checkout/sessions/${item.session_id}`);

        item.status = session.payment_status === "paid" ? "approved" : (session.status === "expired" ? "declined" : "created");
        item.payment_id = session.payment_intent || "-";

        console.log(`[2] Статус ${item.order_id}: ${item.status}`);

        res.writeHead(200, { "Content-Type": "application/json; charset=utf-8" });
        res.end(JSON.stringify({ session, isSigValid: true, item }));
      } catch (err) {
        const statusCode = err.statusCode || (err instanceof SyntaxError ? 400 : 502);
        res.writeHead(statusCode, { "Content-Type": "application/json; charset=utf-8" });
        res.end(JSON.stringify({ error: err.message }));
      }
    });
    return;
  }

  if (req.method === "POST" && req.url === "/api/stripe-callback") {
    res.writeHead(200, { "Content-Type": "text/plain; charset=utf-8" });
    return res.end("Use /api/check-status to verify the Checkout Session");
  }

  if (req.method === "GET" && req.url === "/api/donations") {
    res.writeHead(200, { "Content-Type": "application/json; charset=utf-8" });
    return res.end(JSON.stringify(donations));
  }

  res.writeHead(404);
  res.end("Not Found");
});

server.listen(3000, () => {
  console.log("Сервер донатів на ЗСУ (Stripe) запущено: http://localhost:3000");
});