#import "@local/nure:0.3.0": pz-lb, style.spacing, style.appendices

#show: pz-lb.with(
  title: "Індивідуальне завдання на 60 балів: підстановочний шифр, DES та захищена платіжна форма",
  subject: "Безпека програм та даних",
  layout: "nure",
  type: "Індивідуальне завдання",
  number: none,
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
Вивчити три напрями захисту інформації: частотний криптоаналіз підстановочного
шифру Цезаря; побудову та використання симетричного блокового шифру DES; а також
організацію захищеної платіжної форми вебзастосунку. Практично реалізувати
дешифрування криптограми, модуль симетричного шифрування й зворотного
перетворення, а також інтеграцію тестового платіжного шлюзу Stripe Checkout.

== Теоретичні відомості

=== Підстановочні шифри та шифр Цезаря
Підстановочний шифр простої заміни замінює кожну літеру відкритого тексту
іншою літерою алфавіту на фіксовану відстань $k$. Для українського алфавіту
потужністю $n=33$ шифрування й дешифрування описуються формулами:

$ y = (x+k) mod n, $
$ x = (y+n-(k mod n)) mod n, $

де $x$ — позиція літери відкритого тексту, а $y$ — позиція літери шифротексту.
Шифр Цезаря не приховує частотні властивості тексту, тому криптоаналіз може
виконуватися шляхом порівняння частот літер криптограми з частотами літер
природної мови.

=== Симетричне блокове шифрування DES
DES обробляє 64-бітові блоки даних із використанням 56 корисних біті ключа.
Алгоритм застосовує початкову перестановку, 16 раундів мережі Фейстеля та
кінцеву перестановку. Формула раундового перетворення має вигляд:

$ L_i = R_(i-1), quad R_i = L_(i-1) xor f(R_(i-1), K_i). $

Функція Фейстеля включає розширення біту, XOR із раундовим ключем, $S$-блоки
та перестановку $P$. Якість перемішування оцінюється ентропією кожної з восьми
бітових позицій байта. Для рівноймовірного розподілу бітів ентропія наближається
до теоретичного максимуму 8 біт.

=== Захищені платіжні форми
Платіжні дані не передаються напряму серверу магазину: користувач переходить
на захищену сторінку Stripe Checkout. Сервер мерчанта використовується для
створення платіжної сесії та перевірки статусу платежу через API. Секретний
ключ зберігається лише на сервері, а підтвердження оплати отримується через
серверну перевірку стану сесії, а не через значення параметрів браузера.

= Частина 1. Криптоаналіз шифру Цезаря
== Індивідуальна криптограма
Отримано текст українською мовою, зашифрований шифром Цезаря:

`ґдгєшрвшя вобосохєлен ґдшигроєш боегрщ рєдоєш ґщеан ргсвфргсг ждоцфввн, чоруовгсг ешаобш гпгдгвш ґг бщеіни чгефдфуцфввн рщюеля`

У криптограмі підраховано частоти літер. Найчастішими є `г` — 13, `о` — 10,
`в` — 9, `ш` — 8, `р` — 8 та `е` — 7 входжень. Для побудови гіпотез найбільш
часті літери криптограми зіставлено з літерами українського алфавіту `о`, `а`,
`н` та `и`.

#figure(
  table(
    columns: 5,
    align: center,
    [Криптограма / еталон], [г (3)], [о (18)], [в (2)], [ш (28)],
    [о (18)], [18], [0], [17], [10],
    [а (0)], [3], [18], [2], [28],
    [н (17)], [19], [1], [18], [11],
    [и (10)], [26], [8], [25], [18],
  ),
  caption: [Кандидатні значення зсуву $k=(y-x) mod 33$],
) <tab-shifts>

Зсув $k=18$ дає осмислений текст: літери криптограми змінюються на відповідні
літери відкритого тексту. Після дешифрування отримано:

«противник намагається приховати масові втрати після вогневого ураження,
завданого силами оборони по місцях зосередження військ»

== Частотний аналіз української поезії
Для побудови статистичного шаблону створено програму мовою Python. Як корпус
даних використано поеми Тараса Шевченка «Гайдамаки» та «Катерина». Програма
зчитує текст у кодуванні UTF-8, обчислює кількість і відсоткову частоту літер,
сортує результати й будує гістограму.

```python
import math
import matplotlib.pyplot as plt


def get_stats(filename: str) -> tuple[dict[str, int], int]:
    alphabet = "абвгґдеєжзиіїйклмнопрстуфхцчшщьюя"
    counts = {ch: 0 for ch in alphabet}
    total = 0

    with open(filename, "r", encoding="utf-8") as file:
        for char in file.read().lower():
            if char in counts:
                counts[char] += 1
                total += 1

    sorted_counts = dict(sorted(counts.items(), key=lambda item: item[1], reverse=True))
    return sorted_counts, total


def plot_histogram(stats: dict[str, int], total: int) -> None:
    letters = list(stats.keys())
    counts = list(stats.values())
    percentages = [count / total * 100 for count in counts]

    fig, ax = plt.subplots(figsize=(12, 7))
    bars = ax.bar(letters, percentages)
    ax.set_title("Частота появи літер в українській поезії")
    ax.set_xlabel("Літери алфавіту")
    ax.set_ylabel("Частота, %")
    ax.grid(axis="y", linestyle="--", alpha=0.6)
    ax.bar_label(bars, fmt="%.2f%%", padding=3, rotation=90)

    top_str = ", ".join(f"{k}: {v}" for k, v in list(stats.items())[:9])
    fig.text(0.02, 0.01, f"Усього літер: {total}. Найчастіші: {top_str}")
    plt.tight_layout()
    plt.show()


if __name__ == "__main__":
    letter_stats, total_letters = get_stats("text.txt")
    plot_histogram(letter_stats, total_letters)
```

За отриманими даними найвищі частоти мають літери `а` — 10.12%, `о` — 9.18%,
`и` — 6.61%, `т` — 5.55%, `н` та `е` — по 5.26%. Отриманий розподіл узгоджується
з вибором ключа $k=18$ під час дешифрування індивідуальної криптограми.

#figure(
  image("../pt-1/1.png", width: 92%),
  caption: [Гістограма частоти літер української поезії],
)

= Частина 2. Реалізація симетричного блокового шифру DES
== Реалізація вебмодуля
Розроблено вебзастосунок на JavaScript із використанням Vue 3. Перетворення
реалізовано без криптографічних бібліотек із застосуванням масивів бітів,
перестановок і побітових операцій. Використано кодування UTF-8 та доповнення
блоків PKCS\#7.

Основні етапи реалізації:
+ перетворення байтів у бітові масиви та виконання перестановки IP;
+ розбиття блока на $L_0$ і $R_0$;
+ генерація раундових ключів із таблиці PC1, циклічних зрушень і PC2;
+ виконання функції Фейстеля, включно із розширенням $E$, $S$-блоками й перестановкою $P$;
+ виконання 16 раундів у прямому й зворотному порядку;
+ перевірка ключа на належність множині слабких і напівслабких ключів.

Ключ довжиною 8 байт перетворюється в 64-бітову форму з бітами непарності.
Якщо ключ задано в шістнадцятковому вигляді, очікується рівно 16 символів.
Для текстового ключа довжина перевіряється як рівно 8 байт у кодуванні UTF-8.

== Основні функції алгоритму
Ключові фрагменти реалізації наведено нижче.

```javascript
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

function feistel(r, roundKey) {
  const expanded = permute(r, E_TABLE);
  const xored = xorBits(expanded, roundKey);
  let sOut = [];
  for (let i = 0; i < 8; i++) {
    const chunk = xored.slice(i * 6, i * 6 + 6);
    const row = (chunk[0] << 1) | chunk[5];
    const col = (chunk[1] << 3) | (chunk[2] << 2)
      | (chunk[3] << 1) | chunk[4];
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
```

== Результати тестування
Текст `Потурайко Назар ПЗПІ-23-8` зашифровано ключем `Secret#1`. Програма
перетворила ключ у HEX-форму `5365637265742331`, а потім сформувала нормалізовану
форму з бітами непарності `5264627364752331`. Отриманий шифротекст передано
до модуля дешифрування. У зворотному перетворенні раундові ключі застосовуються
у порядку $K_16 dots K_1$, після чого текст успішно відновлено без зайвих байт.

#figure(
  image("../lw-1/images/1.png", width: 42%),
  caption: [Шифрування тексту та нормалізація бітів непарності ключа],
)

#figure(
  image("../lw-1/images/2.png", width: 50%),
  caption: [Коректне дешифрування тексту],
)

Для контролю слабких ключів реалізовано множину з 4 слабких і 12 напівслабких
ключів DES. Спроба використати напівслабкий ключ `01FE01FE01FE01FE` призводить
до зупинки операції із повідомленням про заборонений ключ.

Для оцінювання дифузії виконано аналіз станів усіх блоків після початкової
перестановки та після кожного раунду. На великих текстових масивах імовірності
бітів наближаються до 0.500, а загальна ентропія байта зростає до значень,
близьких до теоретичного максимуму 8 біт.

#figure(
  image("../lw-1/images/3.png", width: 100%),
  caption: [Динаміка ентропії байта на прикладі текстової вибірки],
)

= Частина 3. Реалізація захищеної платіжної форми Stripe
== Архітектура застосунку
Розроблено Node.js застосунок без сторонніх залежностей. Сервер працює на порту
3000 і реалізує:
- видачу вебінтерфейсу `index.html`;
- створення платіжної сесії Stripe Checkout;
- перевірку стану транзакції через серверний API-запит;
- журналування локальних записів про благодійні внески.

Сервер запитує дані форми, формує унікальний `order_id`, перераховує суму у
мінімальні одиниці валюти та викликає API Stripe із секретним ключем у заголовку
Authorization.

== Серверна логіка

```javascript
const http = require("node:http");

const STRIPE_SECRET_KEY = process.env.STRIPE_SECRET_KEY || "sk_test_...";
const STRIPE_API_URL = "https://api.stripe.com/v1";

async function stripeRequest(method, endpoint, params) {
  const headers = {
    Authorization: "Bearer " + STRIPE_SECRET_KEY,
    Accept: "application/json"
  };
  let body;

  if (params) {
    headers["Content-Type"] = "application/x-www-form-urlencoded";
    body = new URLSearchParams(params).toString();
  }

  const response = await fetch(STRIPE_API_URL + endpoint,
    { method, headers, body });
  const data = await response.json();
  if (!response.ok) throw new Error(data.error?.message || "Stripe API error");
  return data;
}
```

Фрагмент створення платіжної сесії:

```javascript
const orderId = "ZSU-" + Date.now();
const sessionParams = {
  mode: "payment",
  "line_items[0][quantity]": "1",
  "line_items[0][price_data][currency]": currency.toLowerCase(),
  "line_items[0][price_data][unit_amount]":
    String(Math.round(Number(amount) * 100)),
  "line_items[0][price_data][product_data][name]":
    `Донат на ЗСУ: ${fundGoal}`,
  success_url:
    `http://localhost:3000/?session_id={CHECKOUT_SESSION_ID}&order_id=${orderId}`,
  cancel_url:
    `http://localhost:3000/?order_id=${orderId}&cancelled=1`
};

const session = await stripeRequest("POST", "/checkout/sessions", sessionParams);
```

Фрагмент перевірки фактичного стану сесії:

```javascript
const session = await stripeRequest(
  "GET",
  `/checkout/sessions/${item.session_id}`
);

item.status = session.payment_status === "paid"
  ? "approved"
  : session.status === "expired" ? "declined" : "created";
item.payment_id = session.payment_intent || "-";
```

== Клієнтська реалізація
Форма дозволяє ввести ім'я благодійника, вибрати ціль збору, суму та валюту
(UAH, EUR або USD). Клієнт надсилає дані на сервер, отримує адресу Stripe
Checkout і перенаправляє користувача до платіжної сторінки.

```javascript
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
  if (!response.ok) throw new Error(data.error);
  window.location.href = data.checkoutUrl;
}
```

== Результат тестування
У тестовому режимі Stripe ініційовано благодійні внески на потреби Збройних Сил
України. Після повернення користувача сервер перевірив сесію через API та оновив
статус платежу на `approved`. У журналі також відображено створені сесії зі
статусом `created` та їхнє оновлення у ручному режимі.

#figure(
  image("../lw-5/1.png", width: 92%),
  caption: [Вебінтерфейс збору донатів і підтвердження статусу оплати],
)

#figure(
  image("../lw-5/2.png", width: 48%),
  caption: [Журнал транзакцій зі статусами approved і created],
)

#figure(
  image("../lw-5/3.png", width: 92%),
  caption: [Журнал сервера із створенням сесії та перевіркою статусу],
)

== Загальні висновки
У роботі було розв'язано три взаємопов'язані завдання з криптографії та захисту
вебзастосунків. Частотний аналіз дозволив визначити зсув шифру Цезаря $k=18$
і успішно дешифрувати індивідуальну криптограму.

Було реалізовано власну версію DES для текстових даних у кодуванні UTF-8 з
підтримкою PKCS\#7. Проведено перевірку парності ключа, блокування слабких і
напівслабких ключів, пряме й зворотне перетворення блоків та аналіз ентропії
по раундах мережі Фейстеля. Результати показали наближення бітових ймовірностей
до рівного розподілу й зростання ентропії до приблизно 8 біт.

Також розроблено платіжний вебзастосунок із серверною інтеграцією Stripe Checkout.
Секретний ключ застосовується лише на сервері, а справжній стан оплати перевіряється
через API після повернення користувача. Це демонструє практичне застосування
криптографічної автентифікації та захисту цілісності платіжного процесу.

#show: appendices
= Додаток А. Структура реалізації
== Структура файлів
- `pt-1/code.py` — підрахунок частоти літер і побудова гістограми;
- `lw-1/code/code.html` — вебреалізація алгоритму DES;
- `lw-5/code/server.js` — серверна частина платіжного застосунку;
- `lw-5/code/index.html` — інтерфейс платіжної форми.

== Множина заборонених ключів DES
Ключі перевіряються як у текстовому вигляді у форматі UTF-8, так і після
перетворення у бітову форму з контролем непарності:

```javascript
const BAD_KEYS_HEX = new Set([
  '0101010101010101', 'FEFEFEFEFEFEFEFE',
  'E0E0E0E0F1F1F1F1', '1F1F1F1F0E0E0E0E',
  '01FE01FE01FE01FE', 'FE01FE01FE01FE01',
  '1FE01FE00EF10EF1', 'E01FE01FF10EF10E',
  '01E001E001F101F1', 'E001E001F101F101',
  '1FFE1FFE0EFE0EFE', 'FE1FFE1FFE0EFE0E',
  '011F011F010E010E', '1F011F010E010E01',
  'E0FEE0FEF1FEF1FE', 'FEE0FEE0FEF1FEF1'
]);
```
