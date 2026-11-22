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

# Require at least one non-whitespace character.
sales_validate_text() {
    if [[ ! "$1" =~ [^[:space:]] ]]; then
        printf 'Este campo es obligatorio.\n' >&2
        return 1
    fi

    return 0
}

# Validate a positive whole quantity within the supported range.
sales_validate_quantity() {
    if [[ ! "$1" =~ ^[1-9][0-9]{0,8}$ ]]; then
        printf 'Cantidad inválida. Debe ser un entero entre 1 y 999999999.\n' >&2
        return 1
    fi

    return 0
}

# Trim surrounding whitespace and convert the value to lowercase.
# Products are stored this way, so the lookup must match.
sales_normalize_label() {
    local value="$1"

    value="${value#"${value%%[![:space:]]*}"}"
    value="${value%"${value##*[![:space:]]}"}"

    printf '%s' "${value,,}"
}

# Read validated input and assign it to the caller's destination variable.
sales_read_input() {
    local _input_prompt="$1"
    local _input_destination="$2"
    local _input_validator="$3"
    local _input_value

    while true; do
        if ! read -r -p "$_input_prompt" _input_value; then
            printf '\nOperación cancelada.\n' >&2
            return 1
        fi

        if "$_input_validator" "$_input_value"; then
            printf -v "$_input_destination" '%s' "$_input_value"
            return 0
        fi
    done
}

# Format integer cents as an amount with a decimal comma.
sales_format_cents() {
    printf '%d,%02d' "$(($1 / 100))" "$(($1 % 100))"
}
