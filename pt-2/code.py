ALPHABET_LOWER = "абвгґдеєжзиіїйклмнопрстуфхцчшщьюя"
ALPHABET_UPPER = "АБВГҐДЕЄЖЗИІЇЙКЛМНОПРСТУФХЦЧШЩЬЮЯ"
N = len(ALPHABET_LOWER)

UKR_FREQ = {
    "о": 9.28, "а": 8.34, "н": 7.10, "і": 6.23, "и": 6.00,
    "в": 5.50, "р": 5.48, "т": 5.32, "е": 4.59, "с": 4.57,
    "к": 3.80, "л": 3.40, "у": 3.38, "д": 3.06, "м": 3.02,
    "п": 2.84, "з": 2.32, "я": 2.16, "ь": 1.83, "б": 1.53,
    "г": 1.50, "ч": 1.41, "й": 1.24, "х": 1.17, "ц": 1.02,
    "ж": 0.94, "ш": 0.71, "ю": 0.70, "є": 0.39, "ї": 0.39,
    "щ": 0.32, "ф": 0.35, "ґ": 0.01,
}


def caesar_encrypt(text: str, key: int) -> str:
    result = []
    for ch in text:
        if ch in ALPHABET_LOWER:
            idx = (ALPHABET_LOWER.index(ch) + key) % N
            result.append(ALPHABET_LOWER[idx])
        elif ch in ALPHABET_UPPER:
            idx = (ALPHABET_UPPER.index(ch) + key) % N
            result.append(ALPHABET_UPPER[idx])
        else:
            result.append(ch)
    return "".join(result)


def caesar_decrypt(ciphertext: str, key: int) -> str:
    return caesar_encrypt(ciphertext, -key)


def brute_force_attack(ciphertext: str) -> list[tuple[int, str]]:
    """Атака повним перебором усіх можливих ключів (1..32)."""
    candidates = []
    for key in range(1, N):
        candidates.append((key, caesar_decrypt(ciphertext, key)))
    return candidates


def chi_squared_score(text: str) -> float:
    """Обчислює статистику хі-квадрат між частотами літер тексту та мови."""
    letters = [ch.lower() for ch in text if ch.lower() in ALPHABET_LOWER]
    total = len(letters)
    if total == 0:
        return float("inf")

    score = 0.0
    for ch, expected_pct in UKR_FREQ.items():
        observed = letters.count(ch)
        expected = total * (expected_pct / 100.0)
        score += ((observed - expected) ** 2) / expected
    return score


def frequency_attack(ciphertext: str) -> tuple[int, str, float]:
    """Автоматичний злам шифру методом частотного аналізу (мінімум хі-квадрат)."""
    best_key = 0
    best_score = float("inf")
    best_text = ciphertext

    for key in range(1, N):
        candidate = caesar_decrypt(ciphertext, key)
        score = chi_squared_score(candidate)
        if score < best_score:
            best_score = score
            best_key = key
            best_text = candidate

    return best_key, best_text, best_score


if __name__ == "__main__":
    secret_key = 14
    original_text = (
        "Безпека програм та даних є важливою складовою сучасної програмної інженерії. "
        "Шифр Цезаря легко зламується за допомогою частотного аналізу або повного перебору."
    )

    encrypted = caesar_encrypt(original_text, secret_key)
    print("=== 1. Шифрування ===")
    print(f"Секретний ключ: {secret_key}")
    print(f"Відкритий текст: {original_text}")
    print(f"Шифротекст:      {encrypted}\n")

    print("=== 2. Атака методом повного перебору (Brute-Force, перші 5 варіантів) ===")
    all_variants = brute_force_attack(encrypted)
    for k, variant in all_variants[:5]:
        print(f"Ключ {k:2d}: {variant[:60]}...")
    print(f"... (усього перевірено {len(all_variants)} ключів)\n")

    found_key, cracked_text, chi2 = frequency_attack(encrypted)
    print("=== 3. Автоматична атака методом частотного аналізу ===")
    print(f"Знайдений ключ:  {found_key} (мінімальне значення хі-квадрат = {chi2:.2f})")
    print(f"Відновлений текст: {cracked_text}")