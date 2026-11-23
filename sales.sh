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

# Load an SQL template from the database directory.
sales_load_template() {
    local template

    if ! template="$(cat "$SALES_DIR/database/$1")"; then
        printf 'Error: no se pudo cargar la consulta de ventas.\n' >&2
        return 1
    fi

    printf '%s' "$template"
}

# Look up a product by name and print "stock|price_cents".
sales_find_product() {
    local template query

    template="$(sales_load_template sales_select_product.sql)" || return 1

    if ! printf -v query "$template" "$(sales_sql_text "$1")"; then
        printf 'Error: no se pudo preparar la consulta de ventas.\n' >&2
        return 1
    fi

    sales_query "$query"
}

# Discount the stock and record the sale in a single transaction.
# Prints 1 when the sale was recorded and 0 when the stock was not enough.
sales_register() {
    local product_name="$1"
    local quantity="$2"
    local template query
    local name_sql user_sql

    template="$(sales_load_template sales_sell.sql)" || return 1

    name_sql="$(sales_sql_text "$product_name")"
    user_sql="$(sales_sql_text "$CURRENT_USER")"

    if ! printf -v query "$template" \
        "$quantity" "$name_sql" "$quantity" \
        "$user_sql" "$quantity" "$name_sql"; then
        printf 'Error: no se pudo preparar la consulta de ventas.\n' >&2
        return 1
    fi

    sales_query "$query"
}

# Ask for a product and a quantity, then sell it to the authenticated user.
sell_product() {
    local name quantity
    local product stock price_cents
    local registered total_cents

    if [[ -z "${CURRENT_USER:-}" ]]; then
        printf 'Debe iniciar sesión para comprar productos.\n' >&2
        return 1
    fi

    sales_initialize || return 1

    printf '\nCOMPRA DE PRODUCTO\n'
    printf '%s\n' '------------------'

    sales_read_input "Nombre del producto: " name sales_validate_text || return 1
    name="$(sales_normalize_label "$name")" || return 1

    if ! product="$(sales_find_product "$name")"; then
        printf 'Error: no se pudo consultar el producto.\n' >&2
        return 1
    fi

    if [[ -z "$product" ]]; then
        printf 'No existe un producto con ese nombre.\n' >&2
        return 1
    fi

    stock="${product%%|*}"
    price_cents="${product#*|}"

    printf 'Stock disponible: %s\n' "$stock"
    printf 'Precio unitario: %s\n' "$(sales_format_cents "$price_cents")"

    sales_read_input "Cantidad a comprar: " quantity sales_validate_quantity || return 1

    if (( quantity > stock )); then
        printf 'ALERTA: stock insuficiente. Solo quedan %s unidades.\n' "$stock" >&2
        return 1
    fi

    if ! registered="$(sales_register "$name" "$quantity")"; then
        printf 'Error: no se pudo registrar la compra.\n' >&2
        return 1
    fi

    if [[ "$registered" != "1" ]]; then
        printf 'ALERTA: el stock cambió y ya no alcanza para la compra.\n' >&2
        return 1
    fi

    total_cents=$((quantity * price_cents))

    printf '\nCompra registrada: %s x %s. Total: %s.\n' \
        "$quantity" "$name" "$(sales_format_cents "$total_cents")"
    return 0
}
