CREATE TABLE IF NOT EXISTS users (
    username TEXT PRIMARY KEY
        CHECK (length(trim(username)) > 0),
    password_hash TEXT NOT NULL
        CHECK (length(password_hash) > 0)
);
