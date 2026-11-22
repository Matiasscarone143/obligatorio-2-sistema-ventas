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
