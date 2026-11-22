#!/bin/bash

# Resolve resource paths relative to this module.
SALES_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || {
    return 1 2>/dev/null || exit 1
}

SALES_DB="$SALES_DIR/data/sales.db"

# Execute SQL with a timeout for database locks.
sales_query() {
    sqlite3 -batch -bail \
        -cmd ".timeout 5000" \
        "$SALES_DB" "$1"
}

# Escape text for use as an SQL string literal.
sales_sql_text() {
    local value="$1"

    value="${value//\'/\'\'}"
    printf "'%s'" "$value"
}

# Create the database file and the sales table if they do not exist.
sales_initialize() {
    local schema_file="$SALES_DIR/database/sales_schema.sql"

    if ! command -v sqlite3 > /dev/null 2>&1; then
        printf 'Error: SQLite no está disponible.\n' >&2
        return 1
    fi

    if [[ ! -r "$schema_file" ]]; then
        printf 'Error: no se pudo acceder al esquema de ventas.\n' >&2
        return 1
    fi

    if ! mkdir -p -- "$SALES_DIR/data"; then
        printf 'Error: no se pudo preparar el almacenamiento.\n' >&2
        return 1
    fi

    if ! sqlite3 -batch -bail \
        -cmd ".timeout 5000" \
        "$SALES_DB" < "$schema_file"; then
        printf 'Error: no se pudo inicializar la base de datos.\n' >&2
        return 1
    fi

    return 0
}
