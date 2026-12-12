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
    ax.set_yticks(range(0, math.ceil(max(percentages)) + 2, 1))
    ax.grid(axis="y", linestyle="--", alpha=0.6)
    ax.bar_label(bars, fmt="%.2f%%", padding=3, rotation=90)

    top_str = ", ".join(f"{k}: {v}" for k, v in list(stats.items())[:9])
    fig.text(0.02, 0.01, f"Усього літер: {total}. Найчастіші: {top_str}")
    plt.tight_layout()
    plt.show()


if __name__ == "__main__":
    letter_stats, total_letters = get_stats("text.txt")
    plot_histogram(letter_stats, total_letters)