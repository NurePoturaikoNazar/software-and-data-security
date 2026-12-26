const DISCOUNT_PERCENT = 50;

function calculateTotal(prices) {
  const sum = prices.reduce((total, price) => total + price, 0);
  return sum * (1 - DISCOUNT_PERCENT / 100);
}

console.log("До сплати: " + calculateTotal([1200, 800, 500]) + " грн");

			 			  