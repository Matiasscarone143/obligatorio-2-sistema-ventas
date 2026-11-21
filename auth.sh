#!/bin/bash

# Resolve resource paths relative to this module.
AUTH_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || {
    return 1 2>/dev/null || exit 1
}

AUTH_DB="$AUTH_DIR/data/sales.db"

# Execute SQL with a timeout for database locks.
auth_query() {
    sqlite3 -batch -bail \
        -cmd ".timeout 5000" \
        "$AUTH_DB" "$1"
}

# Escape text for use as an SQL string literal.
auth_sql_text() {
    local value="$1"

    value="${value//\'/\'\'}"
    printf "'%s'" "$value"
}

# Create the database file and the users table if they do not exist.
auth_initialize() {
    local schema_file="$AUTH_DIR/database/users_schema.sql"

    if ! command -v sqlite3 > /dev/null 2>&1; then
        printf 'Error: SQLite no está disponible.\n' >&2
        return 1
    fi

    if [[ ! -r "$schema_file" ]]; then
        printf 'Error: no se pudo acceder al esquema de usuarios.\n' >&2
        return 1
    fi

    if ! mkdir -p -- "$AUTH_DIR/data"; then
        printf 'Error: no se pudo preparar el almacenamiento.\n' >&2
        return 1
    fi

    if ! sqlite3 -batch -bail \
        -cmd ".timeout 5000" \
        "$AUTH_DB" < "$schema_file"; then
        printf 'Error: no se pudo inicializar la base de datos.\n' >&2
        return 1
    fi

    return 0
}
