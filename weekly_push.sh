#!/bin/bash

# Weekly upload of the local repository to GitHub.
#
# Commits pending changes, reports how many lines were modified during the
# last week (or warns when there were no commits), records the result in
# README.md and pushes the current branch to the remote repository.
#
# Weekly scheduling with cron (edit with "crontab -e", list with "crontab -l"):
#
#   0 9 * * 1 /absolute/path/to/weekly_push.sh >> "$HOME/weekly_push.log" 2>&1
#
# That runs it every Monday at 09:00. Keep the log file outside the repository.
# Cron has no terminal, so the remote must authenticate without prompting
# (SSH key or stored credentials).

# Resolve the repository directory independently of the working directory.
WEEKLY_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || {
    return 1 2>/dev/null || exit 1
}

WEEKLY_REMOTE="origin"

# Branches where nobody commits directly; all work goes through feature/*.
WEEKLY_PROTECTED_BRANCHES=("main" "develop")

# Run git against the repository that contains this script.
weekly_git() {
    git -C "$WEEKLY_DIR" "$@"
}

# Print a timestamped message; format and arguments mirror printf.
weekly_log() {
    local fmt="$1"; shift
    # shellcheck disable=SC2059
    printf "[$(date '+%Y-%m-%d %H:%M:%S')] $fmt" "$@"
}

# Verify that git is installed.
weekly_check_git() {
    if ! command -v git > /dev/null 2>&1; then
        weekly_log 'Error: Git no está disponible.\n' >&2
        return 1
    fi

    return 0
}

# Verify that the script lives inside a git repository with the remote set.
weekly_check_repository() {
    if ! weekly_git rev-parse --is-inside-work-tree > /dev/null 2>&1; then
        weekly_log 'Error: %s no es un repositorio de Git.\n' "$WEEKLY_DIR" >&2
        return 1
    fi

    if ! weekly_git remote get-url "$WEEKLY_REMOTE" > /dev/null 2>&1; then
        weekly_log 'Error: no existe el repositorio remoto "%s".\n' "$WEEKLY_REMOTE" >&2
        return 1
    fi

    return 0
}

# Print the name of the current branch.
weekly_current_branch() {
    weekly_git symbolic-ref --short HEAD 2> /dev/null
}

# Refuse to run on protected branches or on a detached HEAD.
weekly_check_branch() {
    local branch protected

    if ! branch="$(weekly_current_branch)" || [[ -z "$branch" ]]; then
        weekly_log 'Error: no hay una rama activa (HEAD desacoplado).\n' >&2
        return 1
    fi

    for protected in "${WEEKLY_PROTECTED_BRANCHES[@]}"; do
        if [[ "$branch" == "$protected" ]]; then
            weekly_log 'Error: no se sube automáticamente la rama "%s".\n' "$branch" >&2
            weekly_log 'Cambie a una rama feature/* y vuelva a ejecutar.\n' >&2
            return 1
        fi
    done

    return 0
}

# Run every check that must pass before touching the repository.
weekly_run_checks() {
    weekly_check_git || return 1
    weekly_check_repository || return 1
    weekly_check_branch || return 1

    return 0
}

# Time window used to count commits and modified lines.
WEEKLY_SINCE="1 week ago"

# Subject of the commits that record the weekly log. They are not real work,
# so they are left out of the counts; otherwise the script would count itself
# and hide the alert for weeks without commits.
WEEKLY_REPORT_SUBJECT="^docs: weekly report"

# Files that must never be committed automatically (the local database and logs).
# The first array is used as a pathspec to read the status; the second one lists
# the same paths to unstage them after "git add -A". Naming an ignored folder in
# the exclude pathspec of "git add" makes it fail, so the exclusion is done here.
WEEKLY_EXCLUDED_PATHS=(":(exclude)data" ":(exclude)*.db" ":(exclude)*.log")
WEEKLY_EXCLUDED_NAMES=("data" "*.db" "*.log")

# Succeed when there are uncommitted changes outside the excluded paths.
weekly_has_pending_changes() {
    local status

    status="$(weekly_git status --porcelain -- . "${WEEKLY_EXCLUDED_PATHS[@]}")" \
        || return 1

    [[ -n "$status" ]]
}

# Commit every pending change outside the excluded paths.
weekly_commit_pending() {
    local message

    message="chore: weekly automatic commit ($(date +%F))"

    if ! weekly_git add -A; then
        weekly_log 'Error: no se pudieron preparar los cambios.\n' >&2
        return 1
    fi

    # Take the excluded paths back out, even if .gitignore does not cover them.
    if ! weekly_git reset -q -- "${WEEKLY_EXCLUDED_NAMES[@]}"; then
        weekly_log 'Error: no se pudieron excluir los archivos locales.\n' >&2
        return 1
    fi

    # Nothing left to commit once the excluded paths are removed.
    if weekly_git diff --cached --quiet; then
        return 0
    fi

    if ! weekly_git commit --quiet -m "$message"; then
        weekly_log 'Error: no se pudo crear el commit semanal.\n' >&2
        return 1
    fi

    weekly_log 'Cambios pendientes confirmados: %s\n' "$message"
    return 0
}

# Print "commits added deleted" for the commits since the last weekly report.
# Falls back to the WEEKLY_SINCE window when no previous report exists.
# Binary files report no line counts and are ignored.
weekly_collect_stats() {
    local commits lines base_ref range

    # Count from the last weekly-report commit so successive runs detect
    # "nothing new since last push" rather than re-counting the whole week.
    base_ref="$(weekly_git log --format="%H" --grep="$WEEKLY_REPORT_SUBJECT" -1 2>/dev/null)"

    if [[ -n "$base_ref" ]]; then
        range="${base_ref}..HEAD"
        if ! commits="$(weekly_git rev-list --count \
            --grep="$WEEKLY_REPORT_SUBJECT" --invert-grep "$range")"; then
            weekly_log 'Error: no se pudo leer el historial de commits.\n' >&2
            return 1
        fi
        if ! lines="$(weekly_git log --numstat --format= \
            --grep="$WEEKLY_REPORT_SUBJECT" --invert-grep "$range" \
            | awk '$1 ~ /^[0-9]+$/ { added += $1; deleted += $2 }
                   END { printf "%d %d", added, deleted }')"; then
            weekly_log 'Error: no se pudieron contar las líneas modificadas.\n' >&2
            return 1
        fi
    else
        if ! commits="$(weekly_git rev-list --count --since="$WEEKLY_SINCE" \
            --grep="$WEEKLY_REPORT_SUBJECT" --invert-grep HEAD)"; then
            weekly_log 'Error: no se pudo leer el historial de commits.\n' >&2
            return 1
        fi
        if ! lines="$(weekly_git log --since="$WEEKLY_SINCE" --numstat --format= \
            --grep="$WEEKLY_REPORT_SUBJECT" --invert-grep \
            | awk '$1 ~ /^[0-9]+$/ { added += $1; deleted += $2 }
                   END { printf "%d %d", added, deleted }')"; then
            weekly_log 'Error: no se pudieron contar las líneas modificadas.\n' >&2
            return 1
        fi
    fi

    printf '%s %s\n' "$commits" "$lines"
}

# Print the message for the user: modified lines, or an alert without commits.
weekly_print_report() {
    local commits="$1"
    local added="$2"
    local deleted="$3"

    if (( commits == 0 )); then
        weekly_log 'ALERTA: no se realizaron commits en la última semana.\n'
        return 0
    fi

    weekly_log 'Líneas modificadas en la última semana: %d (+%d / -%d) en %d commit(s).\n' \
        "$((added + deleted))" "$added" "$deleted" "$commits"
}

WEEKLY_README="$WEEKLY_DIR/README.md"
WEEKLY_LOG_TITLE="## Registro semanal"

# Append a row to the weekly log table in README.md.
# The log is the last section of the file; the title and the table header are
# created the first time. Arguments: branch, commits, added, deleted.
weekly_append_log() {
    local branch="$1"
    local commits="$2"
    local added="$3"
    local deleted="$4"
    local timestamp lines status

    timestamp="$(date '+%Y-%m-%d %H:%M')"

    if (( commits == 0 )); then
        lines="-"
        status="ALERTA: sin commits"
    else
        lines="$((added + deleted)) (+$added / -$deleted)"
        status="OK"
    fi

    # Make sure the file ends with a newline before appending.
    if [[ -s "$WEEKLY_README" && -n "$(tail -c 1 "$WEEKLY_README")" ]]; then
        printf '\n' >> "$WEEKLY_README" || return 1
    fi

    if [[ ! -f "$WEEKLY_README" ]] \
        || ! grep -qxF "$WEEKLY_LOG_TITLE" "$WEEKLY_README"; then
        {
            [[ -s "$WEEKLY_README" ]] && printf '\n'
            printf '%s\n\n' "$WEEKLY_LOG_TITLE"
            printf '| Fecha | Rama | Commits | Líneas modificadas | Estado |\n'
            printf '|---|---|---|---|---|\n'
        } >> "$WEEKLY_README" || return 1
    fi

    printf '| %s | %s | %d | %s | %s |\n' \
        "$timestamp" "$branch" "$commits" "$lines" "$status" \
        >> "$WEEKLY_README"
}

# Commit the updated README.md.
weekly_commit_log() {
    local message

    message="docs: weekly report ($(date +%F))"

    if ! weekly_git add -- "$WEEKLY_README"; then
        weekly_log 'Error: no se pudo preparar el README.md.\n' >&2
        return 1
    fi

    if ! weekly_git commit --quiet -m "$message" -- "$WEEKLY_README"; then
        weekly_log 'Error: no se pudo confirmar el registro semanal.\n' >&2
        return 1
    fi

    weekly_log 'Registro semanal confirmado: %s\n' "$message"
    return 0
}

# Push the branch to the remote, setting the upstream if it is not set yet.
# Prompts are disabled so a missing credential fails instead of hanging.
weekly_push_branch() {
    local branch="$1"

    if ! GIT_TERMINAL_PROMPT=0 git -C "$WEEKLY_DIR" push --quiet \
        --set-upstream "$WEEKLY_REMOTE" "$branch"; then
        weekly_log 'Error: no se pudo subir la rama "%s" a "%s".\n' \
            "$branch" "$WEEKLY_REMOTE" >&2
        return 1
    fi

    weekly_log 'Rama "%s" subida a "%s".\n' "$branch" "$WEEKLY_REMOTE"
    return 0
}

# Entry point.
weekly_main() {
    local commits added deleted

    weekly_run_checks || return 1

    if weekly_has_pending_changes; then
        weekly_commit_pending || return 1
    fi

    read -r commits added deleted < <(weekly_collect_stats) || return 1
    weekly_print_report "$commits" "$added" "$deleted"

    if ! weekly_append_log "$(weekly_current_branch)" \
        "$commits" "$added" "$deleted"; then
        weekly_log 'Error: no se pudo escribir el registro en el README.md.\n' >&2
        return 1
    fi

    weekly_commit_log || return 1
    weekly_push_branch "$(weekly_current_branch)" || return 1

    return 0
}

# Run only when executed directly, not when sourced.
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    weekly_main "$@"
fi
