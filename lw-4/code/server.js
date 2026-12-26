const http = require("node:http");
const fs = require("node:fs");
const path = require("node:path");
const crypto = require("node:crypto");

const PORT = 3000;
const MAX_BODY = 1024 * 1024;
const PAGES = {
  "/": ["index.html", "text/html"],
  "/dh.js": ["dh.js", "text/javascript"],
  "/chat.js": ["chat.js", "text/javascript"],
};
const users = new Map();

function broadcast(event, data) {
  for (const user of users.values()) send(user, event, data);
}

function send(user, event, data) {
  user.stream?.write(`event: ${event}\ndata: ${JSON.stringify(data)}\n\n`);
}

function broadcastUsers() {
  broadcast("users", [...users.values()].map(({ id, name, publicKey }) => ({ id, name, publicKey })));
}

function findSender(token) {
  const user = [...users.values()].find((item) => item.token === token);
  if (!user) throw new Error("Користувача не знайдено");
  return user;
}

function join({ name, publicKey }) {
  const cleanName = String(name || "").trim().slice(0, 30);
  if (!cleanName) throw new Error("Вкажіть ім'я");
  if ([...users.values()].some((user) => user.name === cleanName)) throw new Error("Це ім'я вже зайняте");
  if (!/^[0-9a-f]{512}$/.test(publicKey)) throw new Error("Некоректний відкритий ключ");
  const user = { id: crypto.randomUUID(), token: crypto.randomUUID(), name: cleanName, publicKey };
  users.set(user.id, user);
  console.log(`[Вхід] ${cleanName}, відкритий ключ Y = ${publicKey.slice(0, 32)}...`);
  return { id: user.id, token: user.token };
}

function relay({ token, packets }) {
  const sender = findSender(token);
  for (const { to, iv, data } of packets) {
    const receiver = users.get(to);
    if (!receiver) continue;
    console.log(`[Повідомлення] ${sender.name} -> ${receiver.name}: ${data}`);
    send(receiver, "message", { from: sender.id, name: sender.name, iv, data });
  }
  return {};
}

function openStream(req, res, token) {
  const user = findSender(token);
  res.writeHead(200, { "Content-Type": "text/event-stream; charset=utf-8", "Cache-Control": "no-cache" });
  user.stream = res;
  broadcastUsers();
  req.on("close", () => {
    users.delete(user.id);
    console.log(`[Вихід] ${user.name}`);
    broadcastUsers();
  });
}

async function readJson(req) {
  let body = "";
  req.setEncoding("utf-8");
  for await (const chunk of req) {
    body += chunk;
    if (body.length > MAX_BODY) throw new Error("Запит завеликий");
  }
  return JSON.parse(body);
}

function sendJson(res, status, data) {
  res.writeHead(status, { "Content-Type": "application/json; charset=utf-8" });
  res.end(JSON.stringify(data));
}

const actions = { "/api/join": join, "/api/send": relay };

const server = http.createServer(async (req, res) => {
  const url = new URL(req.url, "http://localhost");
  try {
    if (req.method === "GET" && Object.hasOwn(PAGES, url.pathname)) {
      const [file, type] = PAGES[url.pathname];
      res.writeHead(200, { "Content-Type": type + "; charset=utf-8" });
      return res.end(fs.readFileSync(path.join(__dirname, file)));
    }
    if (req.method === "GET" && url.pathname === "/api/events") {
      return openStream(req, res, url.searchParams.get("token"));
    }
    if (req.method === "POST" && Object.hasOwn(actions, url.pathname)) {
      return sendJson(res, 200, actions[url.pathname](await readJson(req)));
    }
    sendJson(res, 404, { error: "Сторінку не знайдено" });
  } catch (error) {
    sendJson(res, 400, { error: error.message });
  }
});

server.listen(PORT, "127.0.0.1", () => {
  console.log("Сервер чату запущено: http://localhost:" + PORT);
});
