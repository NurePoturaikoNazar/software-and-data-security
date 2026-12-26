const fs = require("node:fs");
const path = require("node:path");
const { SIZES, digest, toBits, countChangedBits } = require("./hash");

const POSITIONS = 40;
const LABELS = { 2: "2 біти", 4: "4 біти", 8: "8 біт" };
const FILES = ["document.docx", "source.js", "image.png"];

function readFile(folder, name) {
  return fs.readFileSync(path.join(__dirname, "files", folder, name));
}

function describe(folder, name) {
  const bytes = readFile(folder, name);
  const row = { "Файл": folder + "/" + name, "Байтів": bytes.length };
  for (const size of SIZES) row[LABELS[size]] = toBits(digest(bytes, size), size);
  return row;
}

function measureDiffusion(size) {
  let total = 0;
  let changed = 0;
  let sufficient = 0;
  for (const name of FILES) {
    const bytes = readFile("original", name);
    const reference = digest(bytes, size);
    for (let i = 0; i < POSITIONS; i++) {
      const position = Math.floor((i * bytes.length) / POSITIONS);
      const initial = bytes[position];
      for (let delta = 1; delta < 256; delta++) {
        bytes[position] = initial ^ delta;
        const share = countChangedBits(reference, digest(bytes, size)) / size;
        total++;
        changed += share;
        if (share >= 0.3) sufficient++;
      }
      bytes[position] = initial;
    }
  }
  return {
    "Дайджест": LABELS[size],
    "Замін байта": total,
    "Середня зміна, %": ((changed / total) * 100).toFixed(2),
    "Змінено ≥ 30 %, % випадків": ((sufficient / total) * 100).toFixed(2),
  };
}

console.log("Дайджести файлів");
console.table(["original", "modified", "collision"].flatMap((folder) => FILES.map((name) => describe(folder, name))));
console.log("Вплив заміни одного байта на дайджест");
console.table(SIZES.map(measureDiffusion));
