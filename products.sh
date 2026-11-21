#!/bin/bash

# Resolve resource paths relative to this module.
PRODUCTS_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || {
    return 1 2>/dev/null || exit 1
}

PRODUCTS_DB="$PRODUCTS_DIR/data/sales.db"

# Execute SQL with a timeout for database locks.
products_query() {
    sqlite3 -batch -bail \
        -cmd ".timeout 5000" \
        "$PRODUCTS_DB" "$1"
}

# Escape text for use as an SQL string literal.
products_sql_text() {
    local value="$1"

    value="${value//\'/\'\'}"
    printf "'%s'" "$value"
}

# Initialize the database and products table.
products_initialize() {
    local schema_file="$PRODUCTS_DIR/database/products_schema.sql"

    if ! command -v sqlite3 > /dev/null 2>&1; then
        printf 'Error: SQLite no está disponible.\n' >&2
        return 1
    fi

    if [[ ! -r "$schema_file" ]]; then
        printf 'Error: no se pudo acceder al esquema de productos.\n' >&2
        return 1
    fi

    if ! mkdir -p -- "$PRODUCTS_DIR/data"; then
        printf 'Error: no se pudo preparar el almacenamiento.\n' >&2
        return 1
    fi

    if ! sqlite3 -batch -bail \
        -cmd ".timeout 5000" \
        "$PRODUCTS_DB" < "$schema_file"; then
        printf 'Error: no se pudo inicializar la base de datos.\n' >&2
        return 1
    fi

    return 0
}

# Require at least one non-whitespace character.
products_validate_text() {
    if [[ ! "$1" =~ [^[:space:]] ]]; then
        printf 'Este campo es obligatorio.\n' >&2
        return 1
    fi

    return 0
}

# Trim surrounding whitespace and convert the value to lowercase.
products_normalize_label() {
    local value="$1"

    value="${value#"${value%%[![:space:]]*}"}"
    value="${value%"${value##*[![:space:]]}"}"

    printf '%s' "${value,,}"
}

# Validate a positive price with an optional comma and up to two decimals.
products_validate_price() {
    if [[ ! "$1" =~ ^(0|[1-9][0-9]{0,6})(,[0-9]{1,2})?$ ]]; then
        printf 'Precio inválido. Utilice coma decimal y hasta dos decimales.\n' >&2
        printf 'Importe máximo permitido: 9999999,99.\n' >&2
        return 1
    fi

    if [[ ! "$1" =~ [1-9] ]]; then
        printf 'El precio debe ser mayor que cero.\n' >&2
        return 1
    fi

    return 0
}

# Validate a non-negative stock quantity within the supported range.
products_validate_stock() {
    if [[ ! "$1" =~ ^(0|[1-9][0-9]{0,8})$ ]]; then
        printf 'Stock inválido. Debe ser un entero entre 0 y 999999999.\n' >&2
        return 1
    fi

    return 0
}

# Read validated input and assign it to the caller's destination variable.
products_read_input() {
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

# Convert a validated price into integer cents.
products_price_to_cents() {
    local price="$1"
    local whole="${price%%,*}"
    local fraction="00"

    if [[ "$price" == *,* ]]; then
        fraction="${price#*,}0"
        fraction="${fraction:0:2}"
    fi

    printf '%s' "$((10#$whole * 100 + 10#$fraction))"
}

# Store validated product data using the SQL template.
products_insert() {
    local name="$1"
    local description="$2"
    local price_cents="$3"
    local stock="$4"
    local template query
    local name_sql description_sql

    if ! template="$(cat "$PRODUCTS_DIR/database/products.sql")"; then
        printf 'Error: no se pudo cargar la consulta de productos.\n' >&2
        return 1
    fi

    name_sql="$(products_sql_text "$name")"
    description_sql="$(products_sql_text "$description")"

    if ! printf -v query "$template" \
        "$name_sql" \
        "$description_sql" \
        "$price_cents" \
        "$stock"; then
        printf 'Error: no se pudo preparar la consulta de productos.\n' >&2
        return 1
    fi

    products_query "$query"
}

# Collect, validate and store a product for the authenticated user.
add_product() {
    local name description price stock
    local price_cents inserted

    if [[ -z "${CURRENT_USER:-}" ]]; then
        printf 'Debe iniciar sesión para registrar productos.\n' >&2
        return 1
    fi

    printf '\nALTA DE PRODUCTO\n'
    printf '%s\n' '----------------'

    products_read_input "Nombre: " name products_validate_text || return 1
    products_read_input "Descripción: " description products_validate_text || return 1
    products_read_input "Precio: " price products_validate_price || return 1
    products_read_input "Stock: " stock products_validate_stock || return 1

    name="$(products_normalize_label "$name")" || return 1
    price_cents="$(products_price_to_cents "$price")" || return 1

    if ! inserted="$(products_insert \
        "$name" "$description" "$price_cents" "$stock")"; then
        printf 'Error: no se pudo registrar el producto.\n' >&2
        return 1
    fi

    if [[ "$inserted" != "1" ]]; then
        printf 'Ya existe un producto con ese nombre.\n' >&2
        return 1
    fi

    printf '\nProducto registrado correctamente.\n'
    return 0
}