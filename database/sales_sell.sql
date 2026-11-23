BEGIN IMMEDIATE;

UPDATE products
SET stock = stock - %s
WHERE name = %s
  AND stock >= %s;

INSERT INTO sales (username, product_id, quantity, unit_price_cents)
SELECT %s, id, %s, price_cents
FROM products
WHERE name = %s
  AND changes() = 1;

COMMIT;

SELECT changes();
