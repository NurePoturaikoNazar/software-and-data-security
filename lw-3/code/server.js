const http = require("node:http");
const fs = require("node:fs");
const path = require("node:path");
const crypto = require("node:crypto");
const { SIZES, digest, toBits } = require("./hash");
const { findCollision } = require("./collision");

const PORT = 3000;
const MAX_BODY = 16 * 1024 * 1024;
const { publicKey, privateKey } = crypto.generateKeyPairSync("rsa", { modulusLength: 2048 });

const decode = (text) => Buffer.from(text, "base64");

function verifySignature(value, signature) {
  try {
    return crypto.publicDecrypt(publicKey, decode(signature)).equals(Buffer.from([value]));
  } catch {
    return false;
  }
}

const routes = {
  "/api/digest": ({ file }) => {
    const bytes = decode(file);
    return Object.fromEntries(SIZES.map((size) => [size, toBits(digest(bytes, size), size)]));
  },
  "/api/collision": ({ original, modified, name, size }) => {
    const result = findCollision(decode(original), decode(modified), name, size);
    return {
      file: result.file.toString("base64"),
      attempts: result.attempts,
      digest: toBits(result.digest, size),
    };
  },
  "/api/sign": ({ file, size }) => {
    const value = digest(decode(file), size);
    const signature = crypto.privateEncrypt(privateKey, Buffer.from([value]));
    return { digest: toBits(value, size), signature: signature.toString("base64") };
  },
  "/api/verify": ({ file, size, signature }) => {
    const value = digest(decode(file), size);
    return { digest: toBits(value, size), valid: verifySignature(value, signature) };
  },
};

async function readJson(req) {
  const chunks = [];
  let length = 0;
  for await (const chunk of req) {
    length += chunk.length;
    if (length > MAX_BODY) throw new Error("Файли завеликі");
    chunks.push(chunk);
  }
  return JSON.parse(Buffer.concat(chunks).toString("utf-8"));
}

function sendJson(res, status, data) {
  res.writeHead(status, { "Content-Type": "application/json; charset=utf-8" });
  res.end(JSON.stringify(data));
}

const server = http.createServer(async (req, res) => {
  if (req.method === "GET" && req.url === "/") {
    res.writeHead(200, { "Content-Type": "text/html; charset=utf-8" });
    return res.end(fs.readFileSync(path.join(__dirname, "index.html")));
  }
  if (req.method !== "POST" || !Object.hasOwn(routes, req.url)) {
    return sendJson(res, 404, { error: "Сторінку не знайдено" });
  }
  try {
    sendJson(res, 200, routes[req.url](await readJson(req)));
  } catch (error) {
    sendJson(res, 400, { error: error.message });
  }
});

server.listen(PORT, "127.0.0.1", () => {
  console.log("Сервер запущено: http://localhost:" + PORT);
});
