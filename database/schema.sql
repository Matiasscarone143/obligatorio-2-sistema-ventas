-- Complete database schema of the sales system.
--
-- It is executed every time the application starts. Every statement uses
-- IF NOT EXISTS, so missing tables are created and existing ones are left
-- untouched. Tables are listed in dependency order: sales references products.

-- Registered users. The password is stored as a salted SHA-512 crypt hash.
CREATE TABLE IF NOT EXISTS users (
    username TEXT PRIMARY KEY
        CHECK (length(trim(username)) > 0),
    password_hash TEXT NOT NULL
        CHECK (length(password_hash) > 0)
);

-- Products available for sale. Prices are stored as integer cents.
CREATE TABLE IF NOT EXISTS products (
    id INTEGER PRIMARY KEY,
    name TEXT NOT NULL UNIQUE CHECK (length(trim(name)) > 0),
    description TEXT NOT NULL CHECK (length(trim(description)) > 0),
    price_cents INTEGER NOT NULL
        CHECK (typeof(price_cents) = 'integer' AND price_cents > 0),
    stock INTEGER NOT NULL
        CHECK (typeof(stock) = 'integer' AND stock >= 0)
);

-- Completed sales; unit_price_cents keeps the price at the time of the sale.
CREATE TABLE IF NOT EXISTS sales (
    id INTEGER PRIMARY KEY,
    username TEXT NOT NULL
        CHECK (length(trim(username)) > 0),
    product_id INTEGER NOT NULL
        REFERENCES products (id),
    quantity INTEGER NOT NULL
        CHECK (typeof(quantity) = 'integer' AND quantity > 0),
    unit_price_cents INTEGER NOT NULL
        CHECK (typeof(unit_price_cents) = 'integer' AND unit_price_cents > 0),
    created_at TEXT NOT NULL
        DEFAULT CURRENT_TIMESTAMP
);
