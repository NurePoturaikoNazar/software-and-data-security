const fs = require("node:fs");
const path = require("node:path");
const zlib = require("node:zlib");
const { SIZES, digest, toBits } = require("./hash");

const MAX_ATTEMPTS = 100000;

function appendWhitespace(bytes, nonce) {
  const suffix = nonce.toString(2).replaceAll("0", " ").replaceAll("1", "\t");
  return Buffer.concat([bytes, Buffer.from("\n" + suffix)]);
}

function setZipComment(bytes, nonce) {
  const end = bytes.lastIndexOf(Buffer.from([0x50, 0x4b, 0x05, 0x06]));
  if (end < 0) throw new Error("Файл не є коректним документом Word");
  const comment = Buffer.from(String(nonce));
  const result = Buffer.concat([bytes.subarray(0, end + 22), comment]);
  result.writeUInt16LE(comment.length, end + 20);
  return result;
}

function insertPngText(bytes, nonce) {
  const end = bytes.lastIndexOf(Buffer.from("IEND")) - 4;
  if (end < 0) throw new Error("Файл не є коректним зображенням PNG");
  const body = Buffer.from("tEXtComment\0" + nonce);
  const length = Buffer.alloc(4);
  length.writeUInt32BE(body.length - 4);
  const checksum = Buffer.alloc(4);
  checksum.writeUInt32BE(zlib.crc32(body));
  return Buffer.concat([bytes.subarray(0, end), length, body, checksum, bytes.subarray(end)]);
}

function insertJpegComment(bytes, nonce) {
  if (bytes.indexOf(Buffer.from([0xff, 0xd8])) !== 0) throw new Error("Файл не є коректним зображенням JPEG");
  const comment = Buffer.from(String(nonce));
  const header = Buffer.from([0xff, 0xfe, 0, comment.length + 2]);
  return Buffer.concat([bytes.subarray(0, 2), header, comment, bytes.subarray(2)]);
}

const EMBEDDERS = {
  ".docx": setZipComment,
  ".png": insertPngText,
  ".jpg": insertJpegComment,
  ".jpeg": insertJpegComment,
};

function findCollision(original, modified, name, size) {
  const embed = EMBEDDERS[path.extname(name).toLowerCase()] || appendWhitespace;
  const target = digest(original, size);
  for (let attempt = 1; attempt <= MAX_ATTEMPTS; attempt++) {
    const candidate = embed(modified, attempt);
    if (digest(candidate, size) === target && !candidate.equals(original)) {
      return { file: candidate, attempts: attempt, digest: target };
    }
  }
  throw new Error("Колізію не знайдено за " + MAX_ATTEMPTS + " спроб");
}

module.exports = { findCollision };

if (require.main === module) {
  const [originalPath, modifiedPath, outputPath, sizeText = "8"] = process.argv.slice(2);
  const size = Number(sizeText);
  if (!outputPath || !SIZES.includes(size)) {
    console.error("Використання: node collision.js <оригінал> <змінений файл> <результат> [2|4|8]");
    process.exit(1);
  }
  const original = fs.readFileSync(originalPath);
  const modified = fs.readFileSync(modifiedPath);
  const result = findCollision(original, modified, modifiedPath, size);
  fs.writeFileSync(outputPath, result.file);
  console.log("Дайджест оригіналу:         " + toBits(digest(original, size), size));
  console.log("Дайджест зміненого файлу:   " + toBits(digest(modified, size), size));
  console.log("Дайджест файлу з колізією:  " + toBits(digest(result.file, size), size));
  console.log("Кількість спроб:            " + result.attempts);
}
