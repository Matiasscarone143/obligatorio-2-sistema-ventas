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

    if ! command -v openssl > /dev/null 2>&1; then
        printf 'Error: OpenSSL no está disponible.\n' >&2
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

# Validate a username: 3 to 20 letters, digits or underscores.
auth_validate_username() {
    if [[ ! "$1" =~ ^[A-Za-z0-9_]{3,20}$ ]]; then
        printf 'Usuario inválido. Use de 3 a 20 letras, números o guiones bajos.\n' >&2
        return 1
    fi

    return 0
}

# Validate a password: 6 to 64 characters, no whitespace.
auth_validate_password() {
    if [[ ! "$1" =~ ^[^[:space:]]{6,64}$ ]]; then
        printf 'Contraseña inválida. Use de 6 a 64 caracteres, sin espacios.\n' >&2
        return 1
    fi

    return 0
}

# Read validated input and assign it to the caller's destination variable.
# The optional fourth argument "secret" hides the typed characters.
auth_read_input() {
    local _input_prompt="$1"
    local _input_destination="$2"
    local _input_validator="$3"
    local _input_mode="${4:-}"
    local _input_value
    local -a _input_flags=(-r)

    if [[ "$_input_mode" == "secret" ]]; then
        _input_flags+=(-s)
    fi

    while true; do
        if ! read "${_input_flags[@]}" -p "$_input_prompt" _input_value; then
            printf '\nOperación cancelada.\n' >&2
            return 1
        fi

        if [[ "$_input_mode" == "secret" ]]; then
            printf '\n'
        fi

        if "$_input_validator" "$_input_value"; then
            printf -v "$_input_destination" '%s' "$_input_value"
            return 0
        fi
    done
}

# Print the SHA-512 crypt hash of a password in the form $6$<salt>$<digest>.
# Without a second argument a new random salt is generated. With a previously
# stored hash as second argument, its salt is reused, so the result can be
# compared against that stored hash to verify a password.
# The password is sent through stdin so it never appears in the process list.
auth_hash_password() {
    local password="$1"
    local stored_hash="${2:-}"
    local salt
    local -a salt_args=()

    if [[ -n "$stored_hash" ]]; then
        IFS='$' read -r _ _ salt _ <<< "$stored_hash"
        salt_args=(-salt "$salt")
    fi

    printf '%s' "$password" | openssl passwd -6 "${salt_args[@]}" -stdin
}

# Store a new user using the SQL template.
auth_insert_user() {
    local username="$1"
    local password_hash="$2"
    local template query

    if ! template="$(cat "$AUTH_DIR/database/users_insert.sql")"; then
        printf 'Error: no se pudo cargar la consulta de usuarios.\n' >&2
        return 1
    fi

    if ! printf -v query "$template" \
        "$(auth_sql_text "$username")" \
        "$(auth_sql_text "$password_hash")"; then
        printf 'Error: no se pudo preparar la consulta de usuarios.\n' >&2
        return 1
    fi

    auth_query "$query"
}

# Register a new user after validating the username and password.
register_user() {
    local username password password_confirm
    local password_hash inserted

    auth_initialize || return 1

    printf '\nREGISTRO DE USUARIO\n'
    printf '%s\n' '-------------------'

    auth_read_input "Usuario: " username auth_validate_username || return 1
    auth_read_input "Contraseña: " password auth_validate_password secret || return 1

    while true; do
        auth_read_input "Confirmar contraseña: " password_confirm \
            auth_validate_password secret || return 1

        if [[ "$password_confirm" == "$password" ]]; then
            break
        fi

        printf 'Las contraseñas no coinciden.\n' >&2
    done

    password_hash="$(auth_hash_password "$password")" || return 1

    if ! inserted="$(auth_insert_user "$username" "$password_hash")"; then
        printf 'Error: no se pudo registrar el usuario.\n' >&2
        return 1
    fi

    if [[ "$inserted" != "1" ]]; then
        printf 'Ya existe un usuario con ese nombre.\n' >&2
        return 1
    fi

    printf '\nUsuario registrado correctamente.\n'
    return 0
}

# Require at least one non-whitespace character.
auth_validate_not_empty() {
    if [[ ! "$1" =~ [^[:space:]] ]]; then
        printf 'Este campo es obligatorio.\n' >&2
        return 1
    fi

    return 0
}

# Print the stored password hash of a user, or nothing if the user is unknown.
auth_find_hash() {
    local username="$1"
    local template query

    if ! template="$(cat "$AUTH_DIR/database/users_select.sql")"; then
        printf 'Error: no se pudo cargar la consulta de usuarios.\n' >&2
        return 1
    fi

    if ! printf -v query "$template" "$(auth_sql_text "$username")"; then
        printf 'Error: no se pudo preparar la consulta de usuarios.\n' >&2
        return 1
    fi

    auth_query "$query"
}

# Authenticate a user and store the username in CURRENT_USER.
login() {
    local username password
    local stored_hash computed_hash

    auth_initialize || return 1

    printf '\nINICIO DE SESIÓN\n'
    printf '%s\n' '----------------'

    auth_read_input "Usuario: " username auth_validate_not_empty || return 1
    auth_read_input "Contraseña: " password auth_validate_not_empty secret || return 1

    if ! stored_hash="$(auth_find_hash "$username")"; then
        printf 'Error: no se pudo consultar el usuario.\n' >&2
        return 1
    fi

    # Hash even when the user does not exist, so both failures behave alike.
    if ! computed_hash="$(auth_hash_password "$password" "$stored_hash")"; then
        printf 'Error: no se pudo verificar la contraseña.\n' >&2
        return 1
    fi

    if [[ -z "$stored_hash" || "$computed_hash" != "$stored_hash" ]]; then
        printf 'Usuario o contraseña incorrectos.\n' >&2
        return 1
    fi

    CURRENT_USER="$username"
    printf '\nSesión iniciada. Bienvenido, %s.\n' "$CURRENT_USER"
    return 0
}
