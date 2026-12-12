#import "@local/nure:0.3.0": pz-lb, style.spacing, style.appendices

#show: pz-lb.with(
  title: "Симетричне блокове шифрування за стандартом DES",
  subject: "Безпека програм та даних",
  layout: "nure",
  type: "ЛБ",
  number: 1,
  edu-program: "ПЗПІ",
  university: "ХНУРЕ",
  mentors: (
    (
      name: "Калиниченко О.В.",
      degree: "доц. каф. ПІ",
      gender: "m",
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
Ознайомитися з принципами побудови симетричних блокових криптосистем на прикладі
стандарту шифрування даних DES (Data Encryption Standard), реалізувати
власний програмний модуль шифрування та дешифрування без використання готових
криптографічних бібліотек, перевірити фільтрацію слабких і напівслабких ключів,
а також дослідити зміну ентропії байта по раундах мережі Фейстеля.

== Теоретичні відомості
Стандарт DES є класичним симетричним блоковим шифром, побудованим на основі
16-раундової мережі Фейстеля. Алгоритм оперує блоками відкритого тексту
розміром 64 біти (8 байтів) та вхідним ключем довжиною 64 біти, з яких
56 бітів безпосередньо визначають криптографічне перетворення, а 8 молодших
бітів у кожному байті використовуються для контролю непарності.

Процес шифрування одного 64-бітного блока складається з таких етапів:
+ Початкова перестановка ($"IP"$) — переупорядкування бітів вхідного блока згідно
  зі стандартною таблицею.
+ Розбиття блока на дві 32-бітні половини: ліву $L_0$ та праву $R_0$.
+ 16 раундів мережі Фейстеля, на кожному з яких виконується перетворення:
  $L_i = R_(i-1), quad R_i = L_(i-1) xor f(R_(i-1), K_i)$
  де $f$ — раундова функція Фейстеля, що включає розширення $E$ ($32 -> 48$ біт),
  додавання за модулем 2 з 48-бітним раундовим ключем $K_i$, нелінійну
  підстановку через вісім $S$-блоків ($48 -> 32$ біти) та пряму перестановку $P$.
+ Кінцева перестановка ($"IP"^(-1)$), застосована до об’єднаного блока $R_16 L_16$.

Для оцінювання якості розсіювання (дифузії) після кожного раунду обчислюється
імовірність $p_i$ появи одиниці в кожній із 8 бітових позицій байта ($i = 0..7$),
після чого визначається сумарна ентропія байта за формулою Шеннона:
$H(x) = -sum_(i=0)^7 (p_i log_2 p_i + (1 - p_i) log_2 (1 - p_i))$
Максимальне значення ентропії байта становить $H_max = 8$ біт і досягається за
умови повної рівноймовірності появи `0` та `1` на всіх бітових позиціях ($p_i = 0.5$).

== Хід виконання роботи
Для виконання лабораторної роботи розроблено вебзастосунок на мові JavaScript із
використанням фреймворку Vue 3. Усі криптографічні перетворення реалізовано
на низькому рівні побітових операцій із підтримкою кодування UTF-8 та
доповнення блоків за стандартом PKCS\#7. Стандартні таблиці перестановок, таблиці підстановок
$S$-блоків, а також множину слабких і напівслабких ключів винесено в окремий
блок констант, наведений у Додатку А.

На першому етапі проведено тестування шифрування текстового рядка
`Потурайко Назар ПЗПІ-23-8` із використанням 8-байтового ключа `Secret#1`
(рисунок 1.1). Програма автоматично перетворила вхідний ключ у шістнадцятковий
вигляд `5365637265742331`, виставила біти контролю непарності (`5264627364752331`)
та сформувала шифротекст.

#figure(
  image("images/1.png", width: 82%),
  caption: [Шифрування вхідного повідомлення та нормалізація бітів парності ключа],
) <fig-enc>

Для перевірки коректності зворотного перетворення отриманий HEX-шифротекст та
ключ `Secret#1` передано до модуля дешифрування (де раундові ключі $K_16 dots K_1$
застосовуються у зворотному порядку). Початковий рядок відновлено без втрат
і зайвих символів доповнення (рисунок 1.2).

#figure(
  image("images/2.png", width: 50%),
  caption: [Зворотне перетворення шифротексту та відновлення вихідного повідомлення],
) <fig-dec>

Для короткого повідомлення було зафіксовано зміну ймовірностей $p_0 dots p_7$
та ентропії байта від початкової перестановки `IP` ($H = 7.7520$ біт) до
16-го раунду ($H = 7.9446$ біт), що відображено на рисунку 1.3.

#figure(
  image("images/3.png", width: 80%),
  caption: [Динаміка зміни ентропії байта по раундах для короткого тексту],
) <fig-ent-short>

Також у програмі реалізовано перевірку вхідного та нормалізованого ключів на
приналежність до множини 4 слабких і 12 напівслабких ключів DES (повний перелік
яких наведено в Додатку А). Під час спроби використати напівслабкий ключ
`01FE01FE01FE01FE` алгоритм заблокував операцію та вивів відповідне
попередження (рисунок 1.4).

#figure(
  image("images/4.png", width: 40%),
  caption: [Спрацювання захисту при виявленні напівслабкого ключа DES],
) <fig-weak>

Відповідно до закону великих чисел, для отримання статистично достовірної
оцінки ентропії проведено експеримент на великому обсязі вхідних даних (25
повторів контрольної фрази, рисунок 1.5).

#figure(
  image("images/5.png", width: 40%),
  caption: [Шифрування великого масиву даних для статистичного аналізу],
) <fig-big-text>

Результати обчислення ентропії для кожного біта байта по раундах на великому
тексті наведено на рисунку 1.6. Вже після перших раундів імовірності $p_0 dots p_7$
стабілізувалися поблизу значення $0.500$, а загальна ентропія байта зросла з
$7.9001$ біт на вході до $7.9882$ біт на 16-му раунді, наблизившись до
теоретичного максимуму $8.0000$ біт.

#figure(
  image("images/6.png", width: 95%),
  caption: [Зростання ентропії байта по раундах до ~7.99 біт на великій вибірці],
) <fig-ent-big>

== Програмна реалізація
Нижче наведено основну логіку криптографічних перетворень та інтерфейсу
розробленого модуля (`index.html`), а константні таблиці перестановок,
$S$-блоки та список заборонених ключів винесено у Додаток А:

```html
<!DOCTYPE html>
<html lang="uk">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>Лабораторна робота №1</title>
  <script src="[https://unpkg.com/vue@3/dist/vue.global.prod.js](https://unpkg.com/vue@3/dist/vue.global.prod.js)"></script>
</head>
<body>
  <div id="app" class="container">
    <div v-if="errorMsg" class="error">{{ errorMsg }}</div>
    <div class="grid-2">
      <div class="card">
        <h2>1. Шифрування (Plaintext -> Ciphertext)</h2>
        <textarea v-model="plainText"></textarea>
        <button @click="fillSampleText">Великий текст</button>
        <input v-model="encKey" placeholder="Secret#1" />
        <button @click="encKey = '0101010101010101'">Тест слабкого ключа</button>
        <button @click="encKey = '01FE01FE01FE01FE'">Тест напівслабкого ключа</button>
        <button @click="handleEncrypt">Зашифрувати та порахувати ентропію</button>
        <textarea v-model="cipherHex"></textarea>
      </div>
      <div class="card">
        <h2>2. Розшифрування (Ciphertext -> Plaintext)</h2>
        <textarea v-model="decCipherInput"></textarea>
        <input v-model="decKey" />
        <button @click="handleDecrypt">Розшифрувати</button>
        <textarea v-model="decryptedText"></textarea>
      </div>
    </div>
  </div>

  <script>
    const { createApp, ref } = Vue;

    function bytesToBits(bytes) {
      const bits = [];
      for (let i = 0; i < bytes.length; i++) {
        for (let b = 7; b >= 0; b--) bits.push((bytes[i] >> b) & 1);
      }
      return bits;
    }

    function bitsToBytes(bits) {
      const bytes = new Uint8Array(bits.length / 8);
      for (let i = 0; i < bytes.length; i++) {
        let val = 0;
        for (let b = 0; b < 8; b++) val = (val << 1) | bits[i * 8 + b];
        bytes[i] = val;
      }
      return bytes;
    }

    function permute(bits, table) {
      return table.map(pos => bits[pos - 1]);
    }

    function xorBits(a, b) {
      return a.map((bit, i) => bit ^ b[i]);
    }

    function leftShift(bits, count) {
      return bits.slice(count).concat(bits.slice(0, count));
    }

    function bytesToHex(bytes) {
      return Array.from(bytes).map(b => b.toString(16).padStart(2, '0').toUpperCase()).join('');
    }

    function hexToBytes(hex) {
      const clean = hex.replace(/\s+/g, '');
      if (!/^[0-9a-fA-F]+$/.test(clean) || clean.length % 2 !== 0) {
        throw new Error('Некоректний формат HEX-рядка.');
      }
      const bytes = new Uint8Array(clean.length / 2);
      for (let i = 0; i < bytes.length; i++) {
        bytes[i] = parseInt(clean.substr(i * 2, 2), 16);
      }
      return bytes;
    }

    function normalizeOddParity(keyBytes) {
      const out = new Uint8Array(8);
      for (let i = 0; i < 8; i++) {
        let b = keyBytes[i] & 0xFE;
        let ones = 0;
        for (let bit = 1; bit < 8; bit++) {
          if ((b >> bit) & 1) ones++;
        }
        out[i] = ones % 2 === 0 ? (b | 1) : b;
      }
      return out;
    }

    function parseAndValidateKey(keyInput) {
      const trimmed = keyInput.trim();
      const rawBytes = /^[0-9a-fA-F]{16}$/.test(trimmed)
        ? hexToBytes(trimmed)
        : new TextEncoder().encode(keyInput);
      if (rawBytes.length !== 8) {
        throw new Error('Ключ повинен мати довжину рівно 8 байт.');
      }
      const rawHex = bytesToHex(rawBytes);
      const parityBytes = normalizeOddParity(rawBytes);
      const parityHex = bytesToHex(parityBytes);
      if (BAD_KEYS_HEX.has(rawHex) || BAD_KEYS_HEX.has(parityHex)) {
        throw new Error('Виявлено слабкий або напівслабкий ключ DES! Оберіть інший ключ.');
      }
      return { rawBytes, parityBytes, rawHex, parityHex };
    }

    function generateRoundKeys(keyBytes) {
      const cd = permute(bytesToBits(keyBytes), PC1);
      let c = cd.slice(0, 28);
      let d = cd.slice(28, 56);
      const roundKeys = [];
      for (let i = 0; i < 16; i++) {
        c = leftShift(c, SHIFTS[i]);
        d = leftShift(d, SHIFTS[i]);
        roundKeys.push(permute(c.concat(d), PC2));
      }
      return roundKeys;
    }

    function feistel(r, roundKey) {
      const expanded = permute(r, E_TABLE);
      const xored = xorBits(expanded, roundKey);
      let sOut = [];
      for (let i = 0; i < 8; i++) {
        const chunk = xored.slice(i * 6, i * 6 + 6);
        const row = (chunk[0] << 1) | chunk[5];
        const col = (chunk[1] << 3) | (chunk[2] << 2) | (chunk[3] << 1) | chunk[4];
        const val = S_BOXES[i][row][col];
        for (let b = 3; b >= 0; b--) sOut.push((val >> b) & 1);
      }
      return permute(sOut, P_TABLE);
    }

    function processBlock(blockBits, roundKeys, recordStates = null) {
      const ipBits = permute(blockBits, IP);
      if (recordStates) recordStates[0].push(...ipBits);
      let l = ipBits.slice(0, 32);
      let r = ipBits.slice(32, 64);
      for (let i = 0; i < 16; i++) {
        const nextL = r;
        const nextR = xorBits(l, feistel(r, roundKeys[i]));
        l = nextL;
        r = nextR;
        if (recordStates) recordStates[i + 1].push(...l, ...r);
      }
      return permute(r.concat(l), IP_INV);
    }

    function padPKCS7(bytes) {
      const padLen = 8 - (bytes.length % 8);
      const padded = new Uint8Array(bytes.length + padLen);
      padded.set(bytes);
      padded.fill(padLen, bytes.length);
      return padded;
    }

    function unpadPKCS7(bytes) {
      const padLen = bytes[bytes.length - 1];
      if (padLen < 1 || padLen > 8) throw new Error('Помилка розшифрування.');
      for (let i = bytes.length - padLen; i < bytes.length; i++) {
        if (bytes[i] !== padLen) throw new Error('Помилка розшифрування.');
      }
      return bytes.slice(0, bytes.length - padLen);
    }

    function calculateEntropyByRounds(roundBitArrays) {
      return roundBitArrays.map((bits, roundIdx) => {
        const totalBytes = bits.length / 8;
        const onesCount = new Array(8).fill(0);
        for (let byteIdx = 0; byteIdx < totalBytes; byteIdx++) {
          for (let bitPos = 0; bitPos < 8; bitPos++) {
            onesCount[bitPos] += bits[byteIdx * 8 + bitPos];
          }
        }
        const probs = onesCount.map(c => c / totalBytes);
        let entropy = 0;
        for (const p of probs) {
          if (p > 0 && p < 1) entropy += -p * Math.log2(p) - (1 - p) * Math.log2(1 - p);
        }
        return { round: roundIdx, probs, entropy };
      });
    }
  </script>
</body>
</html>
```

== Висновки
Під час виконання лабораторної роботи було вивчено архітектуру та криптографічні перетворення симетричного блокового шифру DES. Було розроблено вебзастосунок на JavaScript та Vue 3, у якому з нуля реалізовано всі етапи алгоритму: початкову й кінцеву перестановки, генерацію 16 раундових ключів із контролем непарності, функцію Фейстеля зі стандартними $S$-блоками, режим доповнення PKCS#7 та блокування всіх 4 слабких і 12 напівслабких ключів. Експериментальний аналіз підтвердив зростання ентропії байта від $7.9001$ до $7.9882$ біт протягом 16 раундів на великій вибірці даних, що наочно демонструє високу якість перемішування бітів та виконання властивості дифузії.

#show: appendices
= Таблиці перестановок, S-блоків та множина слабких ключів DES
```javascript
const IP = [
  58,50,42,34,26,18,10,2, 60,52,44,36,28,20,12,4,
  62,54,46,38,30,22,14,6, 64,56,48,40,32,24,16,8,
  57,49,41,33,25,17,9,1,  59,51,43,35,27,19,11,3,
  61,53,45,37,29,21,13,5, 63,55,47,39,31,23,15,7
];

const IP_INV = [
  40,8,48,16,56,24,64,32, 39,7,47,15,55,23,63,31,
  38,6,46,14,54,22,62,30, 37,5,45,13,53,21,61,29,
  36,4,44,12,52,20,60,28, 35,3,43,11,51,19,59,27,
  34,2,42,10,50,18,58,26, 33,1,41,9,49,17,57,25
];

const E_TABLE = [
  32,1,2,3,4,5, 4,5,6,7,8,9, 8,9,10,11,12,13, 12,13,14,15,16,17,
  16,17,18,19,20,21, 20,21,22,23,24,25, 24,25,26,27,28,29, 28,29,30,31,32,1
];

const P_TABLE = [
  16,7,20,21,29,12,28,17, 1,15,23,26,5,18,31,10,
  2,8,24,14,32,27,3,9,    19,13,30,6,22,11,4,25
];

const PC1 = [
  57,49,41,33,25,17,9,  1,58,50,42,34,26,18,
  10,2,59,51,43,35,27,  19,11,3,60,52,44,36,
  63,55,47,39,31,23,15, 7,62,54,46,38,30,22,
  14,6,61,53,45,37,29,  21,13,5,28,20,12,4
];

const PC2 = [
  14,17,11,24,1,5,   3,28,15,6,21,10,
  23,19,12,4,26,8,   16,7,27,20,13,2,
  41,52,31,37,47,55, 30,40,51,45,33,48,
  44,49,39,56,34,53, 46,42,50,36,29,32
];

const SHIFTS = [1,1,2,2,2,2,2,2,1,2,2,2,2,2,2,1];

const S_BOXES = [
  [
    [14,4,13,1,2,15,11,8,3,10,6,12,5,9,0,7],
    [0,15,7,4,14,2,13,1,10,6,12,11,9,5,3,8],
    [4,1,14,8,13,6,2,11,15,12,9,7,3,10,5,0],
    [15,12,8,2,4,9,1,7,5,11,3,14,10,0,6,13]
  ],
  [
    [15,1,8,14,6,11,3,4,9,7,2,13,12,0,5,10],
    [3,13,4,7,15,2,8,14,12,0,1,10,6,9,11,5],
    [0,14,7,11,10,4,13,1,5,8,12,6,9,3,2,15],
    [13,8,10,1,3,15,4,2,11,6,7,12,0,5,14,9]
  ],
  [
    [10,0,9,14,6,3,15,5,1,13,12,7,11,4,2,8],
    [13,7,0,9,3,4,6,10,2,8,5,14,12,11,15,1],
    [13,6,4,9,8,15,3,0,11,1,2,12,5,10,14,7],
    [1,10,13,0,6,9,8,7,4,15,14,3,11,5,2,12]
  ],
  [
    [7,13,14,3,0,6,9,10,1,2,8,5,11,12,4,15],
    [13,8,11,5,6,15,0,3,4,7,2,12,1,10,14,9],
    [10,6,9,0,12,11,7,13,15,1,3,14,5,2,8,4],
    [3,15,0,6,10,1,13,8,9,4,5,11,12,7,2,14]
  ],
  [
    [2,12,4,1,7,10,11,6,8,5,3,15,13,0,14,9],
    [14,11,2,12,4,7,13,1,5,0,15,10,3,9,8,6],
    [4,2,1,11,10,13,7,8,15,9,12,5,6,3,0,14],
    [11,8,12,7,1,14,2,13,6,15,0,9,10,4,5,3]
  ],
  [
    [12,1,10,15,9,2,6,8,0,13,3,4,14,7,5,11],
    [10,15,4,2,7,12,9,5,6,1,13,14,0,11,3,8],
    [9,14,15,5,2,8,12,3,7,0,4,10,1,13,11,6],
    [4,3,2,12,9,5,15,10,11,14,1,7,6,0,8,13]
  ],
  [
    [4,11,2,14,15,0,8,13,3,12,9,7,5,10,6,1],
    [13,0,11,7,4,9,1,10,14,3,5,12,2,15,8,6],
    [1,4,11,13,12,3,7,14,10,15,6,8,0,5,9,2],
    [6,11,13,8,1,4,10,7,9,5,0,15,14,2,3,12]
  ],
  [
    [13,2,8,4,6,15,11,1,10,9,3,14,5,0,12,7],
    [1,15,13,8,10,3,7,4,12,5,6,11,0,14,9,2],
    [7,11,4,1,9,12,14,2,0,6,10,13,15,3,5,8],
    [2,1,14,7,4,10,8,13,15,12,9,0,3,5,6,11]
  ]
];

const BAD_KEYS_HEX = new Set([
  '0101010101010101', 'FEFEFEFEFEFEFEFE', 'E0E0E0E0F1F1F1F1', '1F1F1F1F0E0E0E0E',
  '01FE01FE01FE01FE', 'FE01FE01FE01FE01', '1FE01FE00EF10EF1', 'E01FE01FF10EF10E',
  '01E001E001F101F1', 'E001E001F101F101', '1FFE1FFE0EFE0EFE', 'FE1FFE1FFE0EFE0E',
  '011F011F010E010E', '1F011F010E010E01', 'E0FEE0FEF1FEF1FE', 'FEE0FEE0FEF1FEF1'
]);
```