#import "@local/nure:0.3.0": pz-lb, style.spacing

#show: pz-lb.with(
title: "Програмна реалізація шифрування даних за допомогою несиметричного криптоалгоритму RSA",
subject: "Безпека програм та даних",
layout: "nure",
type: "ЛБ",
number: 2,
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
Освоїти методику роботи асиметричних криптографічних алгоритмів з відкритим
ключем та реалізувати клієнт-серверний вебзастосунок для захищеного передавання
даних за допомогою стандарту RSA-OAEP із використанням вбудованих криптографічних
програмних інтерфейсів.

== Теоретичні відомості
Асиметрична криптографія (криптографія з відкритим ключем) використовує пару
математично пов’язаних ключів: відкритий ключ (public key), який вільно
публікується та застосовується для шифрування повідомлень, і закритий ключ
(private key), який зберігається в таємниці власником та застосовується для
дешифрування.

Стійкість алгоритму RSA ґрунтується на обчислювальній складності задачі
факторизації (розкладання) великих складених чисел на прості співмножники.
Процедура генерації ключів складається з таких етапів:

Обираються два великих випадкових прості числа $p$ та $q$ (у сучасних
системах розміром від 1024 до 2048 бітів кожне).
Обчислюється модуль $n = p dot q$ та значення функції Ейлера
$phi(n) = (p - 1)(q - 1)$.
Обирається відкрита експонента $e$ ($1 < e < phi(n)$), взаємно проста з
$phi(n)$ (зазвичай використовується просте число Ферма $e = 65537$).
Обчислюється закрита експонента $d$, мультиплікативно обернена до $e$ за
модулем $phi(n)$: $d dot e equiv 1 (mod phi(n))$.

Відкритим ключем є пара $(e, n)$, закритим — пара $(d, n)$. Шифрування та
розшифрування блока даних $M < n$ описуються формулами модульного піднесення
до степеня:
$C = M^e mod n, quad M = C^d mod n$

На практиці замість «сирого» RSA застосовується схема оптимального
асиметричного шифрування з доповненням RSA-OAEP (Optimal Asymmetric Encryption
Padding), яка додає криптографічно стійку випадкову сіль перед піднесенням до
степеня, захищаючи шифротекст від атак на основі підібраного шифротексту та
детермінованості шифрування.

== Хід виконання роботи
Відповідно до завдання лабораторної роботи розроблено клієнт-серверний
вебзастосунок, що використовує стандартні криптографічні інтерфейси без
сторонніх криптобібліотек:

на серверній стороні (Node.js) використано вбудований модуль `node:crypto`
для генерації пари 2048-бітних ключів RSA (`generateKeyPairSync`) у форматах
SPKI PEM (відкритий ключ) та PKCS#8 PEM (закритий ключ), а також функцію
`privateDecrypt` зі схемою доповнення `RSA_PKCS1_OAEP_PADDING` та хеш-функцією
SHA-256; на клієнтській стороні (вебінтерфейс) використано вбудований браузерний
інтерфейс `Web Crypto API` (`window.crypto.subtle`) для імпорту відкритого
ключа сервера (`importKey`), перетворення тексту в масив байтів UTF-8,
шифрування даних (`encrypt` за алгоритмом `RSA-OAEP`) та кодування
результату у формат Base64 перед передаванням на сервер через HTTP POST.

Лістинг серверної частини застосунку (`server.js`):

```javascript
const http = require("node:http");
const fs = require("node:fs");
const path = require("node:path");
const crypto = require("node:crypto");

const { publicKey, privateKey } = crypto.generateKeyPairSync("rsa", {
  modulusLength: 2048,
  publicKeyEncoding: { type: "spki", format: "pem" },
  privateKeyEncoding: { type: "pkcs8", format: "pem" },
});

const messagesLog = [];

function decryptRSA(base64Cipher) {
  const buffer = Buffer.from(base64Cipher, "base64");
  const decrypted = crypto.privateDecrypt(
    {
      key: privateKey,
      padding: crypto.constants.RSA_PKCS1_OAEP_PADDING,
      oaepHash: "sha256",
    },
    buffer
  );
  return decrypted.toString("utf-8");
}

const server = http.createServer((req, res) => {
  if (req.method === "GET" && req.url === "/") {
    const html = fs.readFileSync(path.join(__dirname, "index.html"), "utf-8");
    res.writeHead(200, { "Content-Type": "text/html; charset=utf-8" });
    return res.end(html);
  }

  if (req.method === "GET" && req.url === "/api/public-key") {
    res.writeHead(200, { "Content-Type": "application/json; charset=utf-8" });
    return res.end(JSON.stringify({ publicKey }));
  }

  if (req.method === "POST" && req.url === "/api/secure-send") {
    let body = "";
    req.on("data", (chunk) => (body += chunk));
    req.on("end", () => {
      try {
        const { encryptedSender, encryptedMessage } = JSON.parse(body);
        const sender = decryptRSA(encryptedSender);
        const message = decryptRSA(encryptedMessage);

        const record = {
          id: messagesLog.length + 1,
          sender,
          message,
          timestamp: new Date().toISOString(),
        };
        messagesLog.push(record);

        console.log("Encrypted Sender (Base64):", encryptedSender);
        console.log("Encrypted Message (Base64):", encryptedMessage);
        console.log("Розшифровані дані на сервері:", record);

        res.writeHead(200, { "Content-Type": "application/json; charset=utf-8" });
        res.end(
          JSON.stringify({
            status: "ok",
            info: "Дані успішно розшифровано закритим ключем сервера (RSA-OAEP / SHA-256)",
            decryptedRecord: record,
          })
        );
      } catch (err) {
        res.writeHead(400, { "Content-Type": "application/json; charset=utf-8" });
        res.end(JSON.stringify({ status: "error", message: err.message }));
      }
    });
    return;
  }

  res.writeHead(404);
  res.end("Not Found");
});

server.listen(3000, () => {
  console.log("Сервер RSA-шифрування запущено: http://localhost:3000");
});

```

Лістинг клієнтської частини застосунку (`index.html`):

```html
<!DOCTYPE html>
<html lang="uk">
<head>
  <meta charset="UTF-8" />
  <title>Лабораторна робота №2 — RSA-OAEP</title>
</head>
<body>
  <div class="container">
    <h1>Захищений обмін даними за алгоритмом RSA-OAEP</h1>
    <textarea id="pubKeyBox" rows="5" readonly></textarea>
    <button onclick="fetchPublicKey()">Отримати відкритий ключ сервера</button>
    <input id="senderInput" value="Потурайко Назар ПЗПІ-23-8" />
    <input id="messageInput" value="Таємне повідомлення для перевірки RSA" />
    <button onclick="encryptAndSend()">Зашифрувати та відправити на сервер</button>
    <pre id="cipherPreview"></pre>
    <pre id="responsePreview"></pre>
  </div>

  <script>
    let importedCryptoKey = null;

    function pemToArrayBuffer(pem) {
      const b64 = pem
        .replace(/-----BEGIN PUBLIC KEY-----/, "")
        .replace(/-----END PUBLIC KEY-----/, "")
        .replace(/\s+/g, "");
      const binary = atob(b64);
      const bytes = new Uint8Array(binary.length);
      for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i);
      return bytes.buffer;
    }

    function arrayBufferToBase64(buffer) {
      const bytes = new Uint8Array(buffer);
      let binary = "";
      for (const b of bytes) binary += String.fromCharCode(b);
      return btoa(binary);
    }

    async function fetchPublicKey() {
      const res = await fetch("/api/public-key");
      const { publicKey } = await res.json();
      document.getElementById("pubKeyBox").value = publicKey;

      importedCryptoKey = await window.crypto.subtle.importKey(
        "spki",
        pemToArrayBuffer(publicKey),
        { name: "RSA-OAEP", hash: "SHA-256" },
        false,
        ["encrypt"]
      );
    }

    async function encryptText(text) {
      const encoded = new TextEncoder().encode(text);
      const encryptedBuf = await window.crypto.subtle.encrypt(
        { name: "RSA-OAEP" },
        importedCryptoKey,
        encoded
      );
      return arrayBufferToBase64(encryptedBuf);
    }

    async function encryptAndSend() {
      if (!importedCryptoKey) await fetchPublicKey();

      const sender = document.getElementById("senderInput").value;
      const message = document.getElementById("messageInput").value;

      const encryptedSender = await encryptText(sender);
      const encryptedMessage = await encryptText(message);

      document.getElementById("cipherPreview").textContent =
        `encryptedSender:\n${encryptedSender}\n\nencryptedMessage:\n${encryptedMessage}`;

      const res = await fetch("/api/secure-send", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ encryptedSender, encryptedMessage }),
      });
      const data = await res.json();
      document.getElementById("responsePreview").textContent = JSON.stringify(data, null, 2);
    }
  </script>
</body>
</html>

```

== Результат виконання
Під час тестування вебзастосунку клієнт запросив відкритий ключ сервера у
форматі SPKI PEM, імпортував його в об’єкт `CryptoKey`, зашифрував дані
відправника та повідомлення за схемою RSA-OAEP (SHA-256) і передав їх у
форматі Base64 на сервер (рисунок 2.1).

#figure(
image("1.png", width: 88%),
caption: [Отримання відкритого ключа, клієнтське шифрування та відповідь сервера],
) 

У консолі сервера зафіксовано надходження даних у зашифрованому вигляді (Base64)
та їх коректне розшифрування закритим ключем сервера без спотворень символів
кирилиці (рисунок 2.2).

#figure(
image("2.png", width: 92%),
caption: [Журнал сервера: отримання зашифрованого пакета та результат дешифрування],
) 

== Висновки
Під час виконання лабораторної роботи було засвоєно принципи роботи
асиметричної криптографії з відкритим ключем та створено клієнт-серверний
вебзастосунок для захищеного обміну даними за стандартом RSA-OAEP (SHA-256).
Із використанням вбудованих криптографічних інтерфейсів Node.js `crypto` та
браузерного Web Crypto API реалізовано генерацію 2048-бітної пари ключів,
передавання відкритого ключа клієнту, шифрування повідомлення на боці
браузера та його успішне розшифрування на сервері.