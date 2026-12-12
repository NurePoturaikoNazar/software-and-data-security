#import "@local/nure:0.3.0": pz-lb, style.spacing

#show: pz-lb.with(
title: "РЕАЛІЗАЦІЯ ПЛАТІЖНОЇ
ФОРМИ ВЕБ-САЙТУ",
subject: "Безпека програм та даних",
layout: "nure",
type: "ЛБ",
number: 5,
edu-program: "ПЗПІ",
university: "ХНУРЕ",
mentors: (
(
name: "Калиниченко О.В.",
degree: "доц. каф. ПІ",
gender: "f",
),
),
authors: (
(
name: "Потурайко Н. І.",
edu-program: "ПЗПІ",
group: "23-8",
gender: "m",
),
),
)

#v(-spacing)
== Мета роботи
Вивчити принципи побудови захищених платіжних форм вебсайтів та механізми
криптографічної автентифікації й перевірки справжності проведення онлайн-оплат
у тестовому середовищі (пісочниці) платіжного шлюзу Stripe.

== Теоретичні відомості
Під час інтеграції сучасних платіжних систем (Stripe, LiqPay, PayPal тощо)
критично важливим завданням є захист цілісності параметрів платежу (суми,
валюти, призначення) та достовірне підтвердження факту списання коштів.
Пряме передавання даних банківської картки через сервер інтернет-магазину
створює високі ризики компрометації конфіденційних реквізитів, тому на
практиці використовується архітектура перенаправлення користувача на захищену
сторінку платіжного шлюзу (Hosted Checkout).

У протоколі Stripe Checkout API безпека взаємодії забезпечується на двох
рівнях:

* Автентифікація серверних API-запитів через захищений протокол HTTPS (TLS) із
використанням секретного ключа мерчанта (`STRIPE_SECRET_KEY`, з префіксом
`sk_test_` у режимі пісочниці) у заголовку `Authorization: Bearer`. Секретний
ключ зберігається виключно на боці сервера і ніколи не передається у браузер
клієнта.
* Верифікація результату платежу шляхом прямого серверного запиту стану
платіжної сесії (`GET /v1/checkout/sessions/{id}`) або перевірки
криптографічного підпису HMAC-SHA256 у webhook-повідомленнях шлюзу. Це
унеможливлює підміну статусу оплати (`paid` / `approved`) шляхом підробки
URL-параметрів повернення користувача у браузері.

== Хід виконання роботи
У межах лабораторної роботи розроблено клієнт-серверний вебзастосунок для
прийому благодійних внесків на потреби Збройних Сил України із підключенням до
тестового режиму платіжного шлюзу Stripe (`Test Mode`).

У застосунку реалізовано:

- вебінтерфейс (`index.html`) із формою введення імені благодійника, вибору
цілі збору (FPV-дрони для 3-ї ОШБр, засоби РЕБ та зв’язок, тактична
медицина), суми та валюти платежу (UAH, EUR, USD), а також панеллю
відображення журналу транзакцій у реальному часі;
серверний застосунок (`server.js`) на платформі Node.js із використанням
вбудованого модуля `node:http` та стандартного Fetch API без сторонніх
залежностей;
- серверний ендпоінт `/api/create-donation`, який генерує унікальний
ідентифікатор замовлення `order_id`, формує запит до `[https://api.stripe.com/v1/checkout/sessions](https://api.stripe.com/v1/checkout/sessions)`
із передаванням метаданих платежу, суми у мінімальних одиницях валюти
(копійках/центах) та URL-адрес повернення (`success_url` із плейсхолдером
`{CHECKOUT_SESSION_ID}` та `cancel_url`);
- серверний ендпоінт `/api/check-status`, який виконує авторизований запит
перевірки стану сесії на серверах Stripe за її унікальним ідентифікатором
`session_id` та оновлює статус платежу (`approved`, `declined` або `created`).

Лістинг серверної частини застосунку (`server.js`):

```javascript
const http = require("node:http");
const fs = require("node:fs");
const path = require("node:path");

const STRIPE_SECRET_KEY = process.env.STRIPE_SECRET_KEY || "sk_test_...";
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

```

Лістинг клієнтської частини застосунку (`index.html`):

```html
<!DOCTYPE html>
<html lang="uk">
<head>
  <meta charset="UTF-8" />
  <title>Лабораторна робота №5 — Донат на ЗСУ (Stripe Test)</title>
</head>
<body>
  <main class="shell">
    <section class="panel main">
      <div class="top">
        <h1>ДОНАТ / ZSU</h1>
        <span class="status-dot"></span>
      </div>
      <div class="field">
        <label for="donorName">Імʼя</label>
        <input id="donorName" value="Потурайко Назар (ПЗПІ-23-8)" />
      </div>
      <div class="field">
        <label for="fundGoal">Ціль</label>
        <select id="fundGoal">
          <option value="FPV-дрони для 3-ї ОШБр">FPV-дрони</option>
          <option value="Засоби РЕБ та зв'язок">РЕБ та зв'язок</option>
          <option value="Тактична медицина">Медицина</option>
        </select>
      </div>
      <div class="grid">
        <div class="field">
          <label for="amount">Сума</label>
          <input id="amount" type="number" value="500" min="1" />
        </div>
        <div class="field">
          <label for="currency">Валюта</label>
          <select id="currency">
            <option value="UAH">UAH</option>
            <option value="EUR">EUR</option>
            <option value="USD">USD</option>
          </select>
        </div>
      </div>
      <button class="pay" onclick="createAndPay()">Оплатити</button>
      <div id="statusMessage" class="message"></div>
    </section>

    <section class="panel log">
      <div class="log-head">
        <h2>Платежі</h2>
        <button class="ghost reload" onclick="loadDonations()">↻</button>
      </div>
      <div id="donationsTable" class="rows"></div>
    </section>
  </main>

  <script>
    function showMessage(text, isError = false) {
      const box = document.getElementById("statusMessage");
      box.style.display = "flex";
      box.classList.toggle("error", isError);
      box.textContent = text;
    }

    async function createAndPay() {
      const payload = {
        donorName: document.getElementById("donorName").value.trim(),
        fundGoal: document.getElementById("fundGoal").value,
        amount: Number(document.getElementById("amount").value),
        currency: document.getElementById("currency").value
      };

      const response = await fetch("/api/create-donation", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(payload)
      });
      const data = await response.json();
      if (!response.ok) return showMessage(data.error, true);

      await loadDonations();
      window.location.href = data.checkoutUrl;
    }

    async function checkStatus(orderId, sessionId) {
      const response = await fetch("/api/check-status", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ order_id: orderId, session_id: sessionId })
      });
      const data = await response.json();
      if (!response.ok) return showMessage(data.error, true);

      showMessage("Статус Stripe оновлено: " + data.item.status);
      await loadDonations();
    }

    async function loadDonations() {
      const response = await fetch("/api/donations");
      const donations = await response.json();
      const table = document.getElementById("donationsTable");

      table.innerHTML = donations.map((item) => {
        const status = item.status || "created";
        const badgeClass = status === "approved" ? "approved" : status === "declined" ? "declined" : "created";
        return `
          <div class="row">
            <div class="amount">${item.amount}<br><small>${item.currency}</small></div>
            <div class="meta">${item.donorName}<br>${item.fundGoal}</div>
            <div>
              <span class="badge ${badgeClass}">${status}</span>
              <br><button class="ghost check" onclick="checkStatus('${item.order_id}', '${item.session_id}')">Статус</button>
            </div>
          </div>`;
      }).join("");
    }

    const params = new URLSearchParams(window.location.search);
    const returnedSessionId = params.get("session_id");
    const returnedOrderId = params.get("order_id");
    if (returnedSessionId || returnedOrderId) {
      checkStatus(returnedOrderId, returnedSessionId);
    } else {
      loadDonations();
    }
  </script>
</body>
</html>

```

== Результат виконання
Під час тестування вебзастосунку було ініційовано благодійні внески на потреби
ЗСУ, виконано перехід на захищену сторінку оплати Stripe Checkout у тестовому
режимі та проведено тестові транзакції. Після повернення користувача на сайт
сервер виконав перевірку статусу сесії через API Stripe і оновив стан платежу
на `approved` (рисунок 5.1).

#figure(
image("1.png", width: 92%),
caption: [Вебінтерфейс збору донатів на ЗСУ та підтвердження статусу оплати Stripe],
) 

У журналі платежів перевірено коректну роботу сервісу з різними валютами
(UAH та EUR) і відображення як завершених оплат (`approved`), так і створених
неоплачених сесій (`created`) із можливістю примусового оновлення їхнього
статусу (рисунок 5.2).

#figure(
image("2.png", width: 78%),
caption: [Журнал транзакцій у різних валютах зі статусами approved та created],
) 

У серверній консолі зафіксовано створення платіжної сесії Stripe Checkout
(`ZSU-1797071729336`), генерацію захищеного посилання `checkout.stripe.com` та
успішну верифікацію статусу `approved` після оплати (рисунок 5.3).

#figure(
image("3.png", width: 92%),
caption: [Журнал сервера: створення Stripe Checkout Session та перевірка статусу],
) 

== Висновки
Під час виконання лабораторної роботи було вивчено принципи безпечної інтеграції
платіжних систем у вебзастосунки та реалізовано сервіс збору благодійних
внесків на ЗСУ з використанням пісочниці платіжного шлюзу Stripe Checkout.
На практиці відпрацьовано створення серверних платіжних сесій за допомогою
секретного API-ключа та верифікацію фактичного статусу транзакцій через
серверні запити до API платіжної системи.