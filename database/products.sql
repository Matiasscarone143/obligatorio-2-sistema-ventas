INSERT INTO products (name, description, price_cents, stock)
VALUES (%s, %s, %s, %s)
ON CONFLICT(name) DO NOTHING;

SELECT changes();
