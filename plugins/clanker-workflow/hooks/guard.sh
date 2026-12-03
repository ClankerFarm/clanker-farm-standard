#!/usr/bin/env bash
# PreToolUse-hook for Bash: stopper handlinger som er vanskelige å angre, før de kjøres.
# Et rekkverk, ikke en sikkerhetsgrense. Exit 2 stopper kallet og viser meldingen til Claude.
set -euo pipefail

stop() {
  printf 'Stoppet av clanker-workflow: %s\nDette gjør utvikleren selv, i egen terminal, hvis det er riktig. Ikke prøv en omvei.\n' "$1" >&2
  exit 2
}

command -v jq >/dev/null 2>&1 || stop 'jq mangler, så sperren kan ikke lese kommandoen. Installer jq (brew install jq).'

input=$(cat)
cmd=$(jq -r '.tool_input.command // empty' <<<"$input" 2>/dev/null || true)
cwd=$(jq -r '.cwd // empty' <<<"$input" 2>/dev/null || true)
[[ -n $cmd ]] || exit 0

branch() { git -C "${cwd:-.}" branch --show-current 2>/dev/null || true; }
protected() { [[ $1 == main || $1 == beta ]]; }

check_gh() {
  case "${1:-} ${2:-}" in
    'release create'|'release upload'|'release delete'|'release edit'|'release delete-asset')
      stop "gh release $2. Releaser lages bare av Actions fra main og beta." ;;
    'workflow run') stop 'gh workflow run. Workflows startes av push og PR, ikke for hånd.' ;;
    'secret set'|'secret delete'|'secret remove') stop "gh secret $2. Secrets settes bare av utvikleren." ;;
    'repo create'|'repo delete'|'repo edit'|'repo rename'|'repo archive'|'repo unarchive')
      stop "gh repo $2. Repoer opprettes og endres av utvikleren." ;;
  esac
  [[ ${1:-} == api ]] || return 0
  shift
  local method='' body=0 graphql=0 a
  while (($#)); do
    a=$1; shift
    case "$a" in
      -X|--method) method=${1:-}; shift || true ;;
      -X*) method=${a#-X} ;;
      --method=*) method=${a#--method=} ;;
      -f|-F|--field|--raw-field|--input) body=1; shift || true ;;
      --field=*|--raw-field=*|--input=*) body=1 ;;
      graphql) graphql=1 ;;
    esac
  done
  method=$(tr '[:lower:]' '[:upper:]' <<<"$method")
  if ((graphql)); then
    [[ $cmd == *mutation* ]] && stop 'gh api graphql med mutation endrer data på GitHub.'
    return 0
  fi
  [[ -n $method && $method != GET ]] && stop "gh api -X $method endrer data på GitHub."
  [[ -z $method && $body -eq 1 ]] && stop 'gh api med -f, -F eller --input blir POST og endrer data på GitHub.'
  return 0
}

check_push() {
  local pos=() a ref
  while (($#)); do
    a=$1; shift
    case "$a" in
      -f|--force|--force-with-lease*|--force-if-includes) stop 'git push --force skriver over historikk.' ;;
      -d|--delete|--mirror|--prune) stop "git push $a sletter grener på origin." ;;
      --no-verify) stop 'git push --no-verify hopper over hooks.' ;;
      -o|--push-option|--repo|--receive-pack|--exec) shift || true ;;
      -*) ;;
      *) pos+=("$a") ;;
    esac
  done
  if ((${#pos[@]} < 2)); then
    protected "$(branch)" && stop "git push fra $(branch). Endringer går til main og beta bare via PR."
    return 0
  fi
  for ref in "${pos[@]:1}"; do
    [[ $ref == +* ]] && stop 'git push med + skriver over historikk.'
    ref=${ref##*:}; ref=${ref#refs/heads/}
    [[ $ref == HEAD ]] && ref=$(branch)
    protected "$ref" && stop "git push til $ref. Endringer går til main og beta bare via PR."
  done
  return 0
}

check_git() {
  while [[ ${1:-} == -C || ${1:-} == -c ]]; do shift 2 || return 0; done
  local sub=${1:-} a skip=0
  shift || return 0
  case "$sub" in
    push) check_push "$@" ;;
    commit)
      for a in "$@"; do
        ((skip)) && { skip=0; continue; }
        case "$a" in
          --no-verify) stop 'git commit --no-verify hopper over hooks.' ;;
          -m|-F|-C|-c|--author|--date) skip=1 ;;
          --*) ;;
          -*n*) stop 'git commit -n hopper over hooks.' ;;
        esac
      done ;;
    config)
      for a in "$@"; do [[ $a == --get* || $a == -l || $a == --list ]] && return 0; done
      for a in "$@"; do [[ $a == credential.* ]] && stop 'git config credential.* endrer hvor passord og tokens lagres.'; done ;;
  esac
  return 0
}

# Del opp i enkeltkommandoer ved &&, ||, ;, | og linjeskift, og sjekk hver.
while IFS= read -r seg; do
  read -ra w <<<"$seg" || true
  while ((${#w[@]})) && [[ ${w[0]} == *=* || ${w[0]} == sudo || ${w[0]} == command ]]; do w=("${w[@]:1}"); done
  ((${#w[@]})) || continue
  case "${w[0]}" in
    gh) check_gh "${w[@]:1}" ;;
    git) check_git "${w[@]:1}" ;;
  esac
done < <(sed -E 's/(&&|\|\||;|\|)/\n/g' <<<"$cmd")
exit 0
