const SIZES = [2, 4, 8];

function rotateLeft(value, shift) {
  return (value << shift) | (value >>> (32 - shift));
}

function hashState(bytes) {
  let state = 0x5a17c3e9;
  for (const byte of bytes) {
    state = Math.imul(rotateLeft(state ^ byte, 5), 0x2c1b3c6d) + 0x3c6ef372;
  }
  state ^= bytes.length;
  state = Math.imul(state ^ (state >>> 15), 0x2c1b3c6d);
  state = Math.imul(state ^ (state >>> 13), 0x297a2d39);
  return (state ^ (state >>> 16)) >>> 0;
}

function digest(bytes, size) {
  if (!SIZES.includes(size)) throw new Error("Довжина дайджесту має бути 2, 4 або 8 біт");
  return hashState(bytes) >>> (32 - size);
}

function toBits(value, size) {
  return value.toString(2).padStart(size, "0");
}

function countChangedBits(a, b) {
  return toBits(a ^ b, 8).replaceAll("0", "").length;
}

module.exports = { SIZES, digest, toBits, countChangedBits };
