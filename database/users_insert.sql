INSERT INTO users (username, password_hash)
VALUES (%s, %s)
ON CONFLICT(username) DO NOTHING;

SELECT changes();
