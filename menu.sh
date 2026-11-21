#!/bin/bash

# Resolve the project directory independently of the working directory.
PROJECT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1

# Store the authenticated username; an empty value means no active session.
CURRENT_USER=""

# Load available modules while the team develops each feature.
load_modules() {
    local module

    for module in auth.sh products.sh sales.sh; do
        if [[ -f "$PROJECT_DIR/$module" ]]; then
            if ! source "$PROJECT_DIR/$module"; then
                printf 'Error al cargar %s.\n' "$module" >&2
                return 1
            fi
        fi
    done

    return 0
}

# Run an available function in the current shell to preserve session changes.
run_action() {
    local action="$1"

    if ! declare -F "$action" > /dev/null; then
        printf 'Esta funcionalidad todavía no está disponible.\n' >&2
        return 1
    fi

    "$action"
}

# Display the options available for the current session.
show_menu() {
    printf '\n================================\n'
    printf '       SISTEMA DE VENTAS\n'
    printf '================================\n'

    if [[ -z "$CURRENT_USER" ]]; then
        printf '1) Registrarse\n'
        printf '2) Iniciar sesión\n'
    else
        printf 'Usuario: %s\n\n' "$CURRENT_USER"
        printf '1) Agregar producto\n'
        printf '2) Comprar producto\n'
        printf '3) Cerrar sesión\n'
    fi

    printf '0) Salir\n\n'
}

# Handle options that do not require an authenticated user.
handle_public_option() {
    case "$1" in
        1) run_action register_user ;;
        2) run_action login ;;
        *) printf 'Opción inválida.\n' >&2 ;;
    esac
}

# Handle options available to authenticated users.
handle_private_option() {
    case "$1" in
        1) run_action add_product ;;
        2) run_action sell_product ;;
        3)
            CURRENT_USER=""
            printf 'Sesión cerrada.\n'
            ;;
        *) printf 'Opción inválida.\n' >&2 ;;
    esac
}

# Keep the application running until the user exits or input ends.
main() {
    local option
    local pause_input

    load_modules || return 1

    while true; do
        show_menu

        if ! read -r -p "Seleccioná una opción: " option; then
            printf '\n'
            return 0
        fi

        if [[ "$option" == "0" ]]; then
            printf 'Hasta luego.\n'
            return 0
        fi

        if [[ -z "$CURRENT_USER" ]]; then
            handle_public_option "$option"
        else
            handle_private_option "$option"
        fi

        read -r -p "Presioná Enter para continuar..." pause_input || return 0
    done
}

main