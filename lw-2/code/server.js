const http = require("node:http");
const fs = require("node:fs");
const path = require("node:path");
const crypto = require("node:crypto");

// 1. Генерація пари RSA-ключів (2048 біт) при старті сервера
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
  // Віддача HTML-інтерфейсу
  if (req.method === "GET" && req.url === "/") {
    const html = fs.readFileSync(path.join(__dirname, "index.html"), "utf-8");
    res.writeHead(200, { "Content-Type": "text/html; charset=utf-8" });
    return res.end(html);
  }

  // Віддача відкритого ключа клієнту (пункт а завдання)
  if (req.method === "GET" && req.url === "/api/public-key") {
    res.writeHead(200, { "Content-Type": "application/json; charset=utf-8" });
    return res.end(JSON.stringify({ publicKey }));
  }

  // Прийом зашифрованих даних, розшифрування та відповідь (пункт б завдання)
  if (req.method === "POST" && req.url === "/api/secure-send") {
    let body = "";
    req.on("data", (chunk) => (body += chunk));
    req.on("end", () => {
      try {
        const { encryptedSender, encryptedMessage } = JSON.parse(body);

        console.log("\n--- Отримано зашифрований пакет від клієнта ---");
        console.log("Encrypted Sender (Base64):", encryptedSender);
        console.log("Encrypted Message (Base64):", encryptedMessage);

        const sender = decryptRSA(encryptedSender);
        const message = decryptRSA(encryptedMessage);

        const record = {
          id: messagesLog.length + 1,
          sender,
          message,
          timestamp: new Date().toISOString(),
        };
        messagesLog.push(record);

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
  console.log("Згенерований відкритий ключ (SPKI PEM):\n" + publicKey);
});