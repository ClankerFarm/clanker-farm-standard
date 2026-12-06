#!/usr/bin/env bash
# PreToolUse hook for Bash: stops actions that are hard to undo, before they run.
# A guardrail, not a security boundary. Exit 2 stops the call and shows the message to Claude.
set -euo pipefail
export LC_ALL=C # character by character, fast even for long commands

stop() {
  printf 'Stopped by clanker-workflow: %s\nThe developer does this themselves, in their own terminal, if it is right. Do not try a workaround.\n' "$1" >&2
  exit 2
}
fail() {
  printf 'Stopped by clanker-workflow: %s\nTell the developer; the guard must be fixed.\n' "$1" >&2
  exit 2
}
# Every other error in the guard also stops the call (exit 1 would let it through).
# Called from trap; shellcheck does not see that.
# shellcheck disable=SC2329
on_exit() { (($1 == 0 || $1 == 2)) || fail "unexpected error in the guard (exit $1)."; }
trap 'on_exit $?' EXIT

command -v jq >/dev/null 2>&1 || stop 'jq is missing, so the guard cannot read the command. Install jq (brew install jq).'

input=$(cat)
cmd=$(jq -r '.tool_input.command // empty' <<<"$input" 2>/dev/null) || fail 'hook input is not valid JSON.'
cwd=$(jq -r '.cwd // empty' <<<"$input" 2>/dev/null) || cwd=''
[[ -n $cmd ]] || exit 0
[[ $cmd == *gh* || $cmd == *git* ]] || exit 0

gdir=${cwd:-.}
branch() { git -C "$gdir" branch --show-current 2>/dev/null || true; }
protected() { [[ $1 == main || $1 == beta ]]; }
lower() { tr '[:upper:]' '[:lower:]' <<<"$1"; }

check_gh() {
  # Global flags (-R/--repo) can come before the subcommand.
  local -a a=()
  while (($#)); do
    case $1 in
      -R|--repo) shift; (($#)) && shift ;;
      -R?*|--repo=*) shift ;;
      *) a+=("$1"); shift ;;
    esac
  done
  ((${#a[@]})) || return 0
  set -- "${a[@]}"
  case "${1:-} ${2:-}" in
    'release create'|'release upload'|'release delete'|'release edit'|'release delete-asset')
      stop "gh release $2. Releases are made only by Actions from main and beta." ;;
    'workflow run') stop 'gh workflow run. Workflows are started by push and PR, not by hand.' ;;
    'secret set'|'secret delete'|'secret remove') stop "gh secret $2. Secrets are set only by the developer." ;;
    'repo create'|'repo delete'|'repo edit'|'repo rename'|'repo archive'|'repo unarchive')
      stop "gh repo $2. Repos are created and changed by the developer." ;;
  esac
  [[ ${1:-} == api ]] || return 0
  shift
  local method='' body=0 graphql=0 x
  while (($#)); do
    x=$1; shift
    case "$x" in
      -X|--method) method=${1:-}; (($#)) && shift ;;
      -X*) method=${x#-X} ;;
      --method=*) method=${x#--method=} ;;
      -f|-F|--field|--raw-field|--input) body=1; (($#)) && shift ;;
      -f?*|-F?*|--field=*|--raw-field=*|--input=*) body=1 ;;
      graphql) graphql=1 ;;
    esac
  done
  method=$(tr '[:lower:]' '[:upper:]' <<<"$method")
  if ((graphql)); then
    [[ $cmd == *mutation* ]] && stop 'gh api graphql with mutation changes data on GitHub.'
    return 0
  fi
  [[ -n $method && $method != GET ]] && stop "gh api -X $method changes data on GitHub."
  [[ -z $method && $body -eq 1 ]] && stop 'gh api with -f, -F or --input becomes POST and changes data on GitHub.'
  return 0
}

check_push() {
  local -a pos=() refs=()
  local x ref repo=0
  while (($#)); do
    x=$1; shift
    case "$x" in
      -f|--force|--force-with-lease*|--force-if-includes) stop 'git push --force overwrites history.' ;;
      -d|--delete|--mirror|--prune) stop "git push $x deletes branches on origin." ;;
      --no-verify) stop 'git push --no-verify skips hooks.' ;;
      --repo) repo=1; (($#)) && shift ;;
      --repo=*) repo=1 ;;
      -o|--push-option|--receive-pack|--exec) (($#)) && shift ;;
      -*) ;;
      *) pos+=("$x") ;;
    esac
  done
  # Without --repo the first positional argument is the remote; the rest are refspecs.
  if ((repo)); then
    ((${#pos[@]})) && refs=("${pos[@]}")
  elif ((${#pos[@]} > 1)); then
    refs=("${pos[@]:1}")
  fi
  if ((${#refs[@]} == 0)); then
    protected "$(branch)" && stop "git push from $(branch). Changes go to main and beta only through a PR."
    return 0
  fi
  for ref in "${refs[@]}"; do
    [[ $ref == +* ]] && stop 'git push with + overwrites history.'
    [[ $ref == :* ]] && stop "git push $ref deletes a branch on origin."
    ref=${ref##*:}; ref=${ref#refs/heads/}
    [[ $ref == HEAD ]] && ref=$(branch)
    protected "$ref" && stop "git push to $ref. Changes go to main and beta only through a PR."
  done
  return 0
}

check_git() {
  gdir=${cwd:-.}
  # Global flags before the subcommand.
  while (($#)); do
    case $1 in
      -C) shift; if (($#)); then if [[ $1 == /* ]]; then gdir=$1; else gdir=$gdir/$1; fi; shift; fi ;;
      -c) shift
        if (($#)); then
          [[ $(lower "$1") == core.hookspath* ]] && stop 'git -c core.hooksPath skips hooks.'
          shift
        fi ;;
      --git-dir|--work-tree|--namespace) shift; (($#)) && shift ;;
      -*) shift ;;
      *) break ;;
    esac
  done
  (($#)) || return 0
  local sub=$1 x skip=0
  shift
  case "$sub" in
    push) check_push "$@" ;;
    commit)
      for x in "$@"; do
        ((skip)) && { skip=0; continue; }
        case "$x" in
          --no-verify) stop 'git commit --no-verify skips hooks.' ;;
          -m|-F|-C|-c|--author|--date) skip=1 ;;
          --*) ;;
          -*n*) stop 'git commit -n skips hooks.' ;;
        esac
      done ;;
    config)
      for x in "$@"; do [[ $x == --get* || $x == -l || $x == --list ]] && return 0; done
      for x in "$@"; do
        [[ $x == credential.* ]] && stop 'git config credential.* changes where passwords and tokens are stored.'
        [[ $(lower "$x") == core.hookspath* ]] && stop 'git config core.hooksPath changes which hooks run.'
      done ;;
  esac
  return 0
}

# One simple command, as words. Remove what comes before the program itself.
check_words() {
  local -a w=("$@")
  while ((${#w[@]})); do
    case ${w[0]} in
      *=*|-*|sudo|command|builtin|exec|nohup|time|nice|env|xargs|then|else|elif|do|if|while|until|'!'|'{'|'}')
        w=("${w[@]:1}") ;;
      *) break ;;
    esac
  done
  ((${#w[@]})) || return 0
  local prog=${w[0]##*/} rest=()
  ((${#w[@]} > 1)) && rest=("${w[@]:1}")
  case $prog in
    gh) ((${#rest[@]})) && check_gh "${rest[@]}" ;;
    git) ((${#rest[@]})) && check_git "${rest[@]}" ;;
    bash|sh|zsh|dash)
      # bash -c 'command': check the string too.
      [[ ${#w[@]} -gt 2 && ${w[1]} == -*c* ]] && scan "${w[2]}" ;;
    eval) ((${#rest[@]})) && scan "${rest[*]}" ;;
  esac
  return 0
}

# Read the command roughly like a shell: '…', "…", \-escape and \-newline. Split into
# simple commands at ; & | ( ) ` $( and newline, and check each one.

scan() {
  local s=$1 i=0 c word='' have=0 rest part
  local n=${#s}
  local -a words=()
  while ((i < n)); do
    c=${s:i:1}
    case $c in
      "'")
        rest=${s:i+1}; part=${rest%%"'"*}
        word+=$part; have=1; i=$((i + ${#part} + 2)) ;;
      '"')
        i=$((i + 1)); have=1
        while ((i < n)) && [[ ${s:i:1} != '"' ]]; do
          if [[ ${s:i:1} == "\\" ]]; then
            case ${s:i+1:1} in
              '"'|"\\"|'$'|'`') word+=${s:i+1:1}; i=$((i + 2)); continue ;;
              $'\n') i=$((i + 2)); continue ;;
            esac
          fi
          word+=${s:i:1}; i=$((i + 1))
        done
        i=$((i + 1)) ;;
      "\\")
        if [[ ${s:i+1:1} != $'\n' ]]; then word+=${s:i+1:1}; have=1; fi
        i=$((i + 2)) ;;
      ' '|$'\t')
        if ((have)); then words+=("$word"); word=''; have=0; fi
        i=$((i + 1)) ;;
      $'\n'|';'|'&'|'|'|'('|')'|'`'|'$')
        if [[ $c == '$' && ${s:i+1:1} != '(' ]]; then word+=$c; have=1; i=$((i + 1)); continue; fi
        if ((have)); then words+=("$word"); word=''; have=0; fi
        if ((${#words[@]})); then check_words "${words[@]}"; fi
        words=(); i=$((i + 1)) ;;
      *) word+=$c; have=1; i=$((i + 1)) ;;
    esac
  done
  if ((have)); then words+=("$word"); fi
  if ((${#words[@]})); then check_words "${words[@]}"; fi
  return 0
}

scan "$cmd"
exit 0
