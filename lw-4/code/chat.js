const $ = (id) => document.getElementById(id);
const peers = new Map();
let me = null;
let updates = Promise.resolve();

const toBase64 = (bytes) => btoa(Array.from(new Uint8Array(bytes), (byte) => String.fromCharCode(byte)).join(""));
const fromBase64 = (text) => Uint8Array.from(atob(text), (char) => char.charCodeAt(0));
const short = (hex) => hex.slice(0, 16) + "…";

async function post(url, data) {
  const response = await fetch(url, { method: "POST", body: JSON.stringify(data) });
  const result = await response.json();
  if (!response.ok) throw new Error(result.error);
  return result;
}

async function deriveKey(shared) {
  const bytes = Uint8Array.from(toHex(shared).match(/../g), (pair) => parseInt(pair, 16));
  const hash = await crypto.subtle.digest("SHA-256", bytes);
  const fingerprint = await crypto.subtle.digest("SHA-256", hash);
  return {
    key: await crypto.subtle.importKey("raw", hash, "AES-GCM", false, ["encrypt", "decrypt"]),
    fingerprint: Array.from(new Uint8Array(fingerprint).slice(0, 4), (byte) => byte.toString(16).padStart(2, "0")).join(" "),
  };
}

function addElement(parent, tag, text, className = "") {
  const element = document.createElement(tag);
  element.textContent = text;
  element.className = className;
  parent.append(element);
  return element;
}

function addNotice(text) {
  addElement($("messages"), "div", text, "notice");
  $("messages").scrollTop = $("messages").scrollHeight;
}

function addMessage(name, text, cipher, own) {
  const item = addElement($("messages"), "div", "", own ? "message own" : "message");
  addElement(item, "strong", name);
  addElement(item, "div", text);
  addElement(item, "small", "Шифротекст: " + cipher);
  $("messages").scrollTop = $("messages").scrollHeight;
}

function renderPeers() {
  $("peers").replaceChildren();
  for (const peer of peers.values()) {
    const item = addElement($("peers"), "li", "");
    addElement(item, "strong", peer.name);
    addElement(item, "div", "Відкритий ключ Y: " + short(peer.publicKey));
    addElement(item, "div", "Відбиток ключа K: " + peer.fingerprint, "fingerprint");
  }
  $("count").textContent = peers.size + 1;
  $("send").disabled = peers.size === 0;
}

async function updateUsers(list) {
  const ids = new Set(list.map((user) => user.id));
  for (const [id, peer] of peers) {
    if (ids.has(id)) continue;
    peers.delete(id);
    addNotice("Вихід із чату: " + peer.name);
  }
  for (const user of list) {
    if (user.id === me.id || peers.has(user.id)) continue;
    const shared = computeSharedKey(me.privateKey, BigInt("0x" + user.publicKey));
    peers.set(user.id, { ...user, ...(await deriveKey(shared)) });
    addNotice("Спільний ключ узгоджено: " + user.name);
  }
  renderPeers();
}

async function receive({ from, name, iv, data }) {
  const peer = peers.get(from);
  const plain = await crypto.subtle.decrypt({ name: "AES-GCM", iv: fromBase64(iv) }, peer.key, fromBase64(data));
  addMessage(name, new TextDecoder().decode(plain), data, false);
}

function enqueue(action) {
  updates = updates.then(action).catch((error) => addNotice("Помилка: " + (error.message || "не вдалося розшифрувати")));
}

async function encryptFor(peer, text) {
  const iv = crypto.getRandomValues(new Uint8Array(12));
  const data = await crypto.subtle.encrypt({ name: "AES-GCM", iv }, peer.key, new TextEncoder().encode(text));
  return { to: peer.id, iv: toBase64(iv), data: toBase64(data) };
}

$("login").onsubmit = async (event) => {
  event.preventDefault();
  $("error").textContent = "";
  try {
    const pair = createKeyPair();
    const name = $("name").value.trim();
    const publicKey = toHex(pair.publicKey);
    const { id, token } = await post("/api/join", { name, publicKey });
    me = { id, token, name, privateKey: pair.privateKey };
    $("login").hidden = true;
    $("chat").hidden = false;
    $("me").textContent = name;
    $("own").textContent = short(publicKey);
    document.title = name + " — захищений чат";
    const stream = new EventSource("/api/events?token=" + token);
    stream.addEventListener("users", (message) => enqueue(() => updateUsers(JSON.parse(message.data))));
    stream.addEventListener("message", (message) => enqueue(() => receive(JSON.parse(message.data))));
    stream.onerror = () => {
      stream.close();
      $("send").disabled = true;
      addNotice("З'єднання із сервером втрачено. Оновіть сторінку, щоб увійти знову.");
    };
    $("text").focus();
  } catch (error) {
    $("error").textContent = error.message;
  }
};

$("form").onsubmit = async (event) => {
  event.preventDefault();
  const text = $("text").value.trim();
  if (!text || peers.size === 0) return;
  try {
    const packets = await Promise.all([...peers.values()].map((peer) => encryptFor(peer, text)));
    await post("/api/send", { token: me.token, packets });
    addMessage(me.name, text, packets[0].data, true);
    $("text").value = "";
  } catch (error) {
    addNotice("Помилка: " + error.message);
  }
};
