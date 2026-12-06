#!/usr/bin/env bash
# Runs the steps in templates/forskning/.github/workflows/ci.yml against made-up repos (A5, A6).
# The steps are read from the template itself (ruby reads YAML), so the test tries what the template actually does.
# A5 downloads gitleaks and runs only in CI (CI=true); locally it is skipped with a message.
# Usage: scripts/test-templates.sh
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
ci="$root/templates/forskning/.github/workflows/ci.yml"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export RUNNER_TEMP="$tmp/runner"; mkdir -p "$RUNNER_TEMP"

fail=0
step() { # job step-name -> script file with env lines and the run block
  ruby -ryaml -e '
    job = YAML.load_file(ARGV[0])["jobs"][ARGV[1]] or abort "job not found: #{ARGV[1]}"
    s = job["steps"].find { |x| x["name"] == ARGV[2] } or abort "step not found: #{ARGV[2]}"
    (job["env"] || {}).merge(s["env"] || {}).each { |k, v| puts "export #{k}=#{v.to_s.inspect}" }
    puts s["run"]' "$ci" "$1" "$2"
}
repo() { # name -> new git repo with one commit
  local d="$tmp/$1"; git init -q -b main "$d"
  git -C "$d" -c user.name=Test -c user.email=test@example.invalid commit -q --allow-empty -m start
  echo "$d"
}
commit() { git -C "$1" add -A && git -C "$1" -c user.name=Test -c user.email=test@example.invalid commit -q -m "$2"; }
expect() { # ok|fail description dir script [text that must appear in the output]
  local want=$1 what=$2 dir=$3 script=$4 text=${5:-} code out
  set +e; out=$(cd "$dir" && bash -e "$script" 2>&1); code=$?; set -e
  if { [[ $want == ok && $code -eq 0 ]] || [[ $want == fail && $code -ne 0 ]]; } &&
     { [[ -z $text ]] || grep -qF -- "$text" <<<"$out"; }; then
    printf 'ok    %s\n' "$what"
  else
    printf 'FAIL  %s (exit %s)\n%s\n' "$what" "$code" "$out"; fail=1
  fi
}

# --- A6: a notebook with output fails with a message about nbstripout.
step ci Notebooks >"$tmp/nb.sh"
cell_out='{"cell_type":"code","execution_count":3,"metadata":{},"source":["print(1)"],"outputs":[{"output_type":"stream","name":"stdout","text":["1\n"]}]}'
cell_clean='{"cell_type":"code","execution_count":null,"metadata":{},"source":["print(1)"],"outputs":[]}'
nb() { printf '{"cells":[%s],"metadata":{},"nbformat":4,"nbformat_minor":5}\n' "$1"; }

d=$(repo nb-clean); mkdir -p "$d/analysis"; nb "$cell_clean" >"$d/analysis/clean.ipynb"; commit "$d" clean
expect ok "A6 notebook without output is accepted" "$d" "$tmp/nb.sh"

d=$(repo nb-output); mkdir -p "$d/analysis"; nb "$cell_out" >"$d/analysis/with output.ipynb"; commit "$d" output
expect fail "A6 notebook with output fails" "$d" "$tmp/nb.sh" "nbstripout"
expect fail "A6 the message names the file" "$d" "$tmp/nb.sh" "analysis/with output.ipynb"

d=$(repo nb-counted); nb "${cell_clean/null/7}" >"$d/a.ipynb"; commit "$d" counted
expect fail "A6 execution_count without output fails" "$d" "$tmp/nb.sh" "nbstripout"

d=$(repo nb-none); echo 'print(1)' >"$d/a.py"; commit "$d" code
expect ok "A6 repo without notebooks is accepted" "$d" "$tmp/nb.sh"

# --- A5: gitleaks finds a made-up AWS key in the history.
if [[ ${CI:-} != true ]]; then
  echo "SKIP   A5 gitleaks (downloads gitleaks; runs in CI)"
else
  step gitleaks gitleaks >"$tmp/gl.sh"
  d=$(repo gl-clean); echo 'x = 1' >"$d/a.py"; commit "$d" clean
  expect ok "A5 repo without secrets is accepted" "$d" "$tmp/gl.sh"

  d=$(repo gl-key)
  # Made-up key, put together here so it does not appear as text in this repo (gitleaks).
  key="AKIA""Z7Q3MPLR5TWX2KDN"
  printf 'aws_access_key_id = "%s"\n' "$key" >"$d/config.py"; commit "$d" key
  git -C "$d" rm -q config.py; commit "$d" "remove key"
  expect fail "A5 a key in an earlier commit fails" "$d" "$tmp/gl.sh" "aws-access-token"

fi

exit "$fail"
