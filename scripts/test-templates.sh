#!/usr/bin/env bash
# Kjører stegene i templates/forskning/.github/workflows/ci.yml mot oppdiktede repoer (A5, A6).
# Stegene hentes fra malen selv (ruby leser YAML), så testen prøver det malen faktisk gjør.
# A5 laster ned gitleaks og kjøres bare i CI (CI=true); lokalt hoppes den over med melding.
# Bruk: scripts/test-templates.sh
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
ci="$root/templates/forskning/.github/workflows/ci.yml"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export RUNNER_TEMP="$tmp/runner"; mkdir -p "$RUNNER_TEMP"

fail=0
step() { # jobb stegnavn -> skriptfil med env-linjer og run-blokken
  ruby -ryaml -e '
    job = YAML.load_file(ARGV[0])["jobs"][ARGV[1]] or abort "fant ikke jobb #{ARGV[1]}"
    s = job["steps"].find { |x| x["name"] == ARGV[2] } or abort "fant ikke steg #{ARGV[2]}"
    (job["env"] || {}).merge(s["env"] || {}).each { |k, v| puts "export #{k}=#{v.to_s.inspect}" }
    puts s["run"]' "$ci" "$1" "$2"
}
repo() { # navn -> nytt git-repo med én commit
  local d="$tmp/$1"; git init -q -b main "$d"
  git -C "$d" -c user.name=Test -c user.email=test@example.invalid commit -q --allow-empty -m start
  echo "$d"
}
commit() { git -C "$1" add -A && git -C "$1" -c user.name=Test -c user.email=test@example.invalid commit -q -m "$2"; }
expect() { # ok|fail beskrivelse dir skript [tekst som skal stå i utskriften]
  local want=$1 what=$2 dir=$3 script=$4 text=${5:-} code out
  set +e; out=$(cd "$dir" && bash -e "$script" 2>&1); code=$?; set -e
  if { [[ $want == ok && $code -eq 0 ]] || [[ $want == fail && $code -ne 0 ]]; } &&
     { [[ -z $text ]] || grep -qF -- "$text" <<<"$out"; }; then
    printf 'ok    %s\n' "$what"
  else
    printf 'FEIL  %s (exit %s)\n%s\n' "$what" "$code" "$out"; fail=1
  fi
}

# --- A6: notebook med output gir feil med beskjed om nbstripout.
step ci Notebooks >"$tmp/nb.sh"
cell_out='{"cell_type":"code","execution_count":3,"metadata":{},"source":["print(1)"],"outputs":[{"output_type":"stream","name":"stdout","text":["1\n"]}]}'
cell_clean='{"cell_type":"code","execution_count":null,"metadata":{},"source":["print(1)"],"outputs":[]}'
nb() { printf '{"cells":[%s],"metadata":{},"nbformat":4,"nbformat_minor":5}\n' "$1"; }

d=$(repo nb-ren); mkdir -p "$d/analyse"; nb "$cell_clean" >"$d/analyse/ren.ipynb"; commit "$d" ren
expect ok "A6 notebook uten output godtas" "$d" "$tmp/nb.sh"

d=$(repo nb-output); mkdir -p "$d/analyse"; nb "$cell_out" >"$d/analyse/med output.ipynb"; commit "$d" output
expect fail "A6 notebook med output feiler" "$d" "$tmp/nb.sh" "nbstripout"
expect fail "A6 meldingen navngir filen" "$d" "$tmp/nb.sh" "analyse/med output.ipynb"

d=$(repo nb-tellet); nb "${cell_clean/null/7}" >"$d/a.ipynb"; commit "$d" tellet
expect fail "A6 execution_count uten output feiler" "$d" "$tmp/nb.sh" "nbstripout"

d=$(repo nb-ingen); echo 'print(1)' >"$d/a.py"; commit "$d" kode
expect ok "A6 repo uten notebooks godtas" "$d" "$tmp/nb.sh"

# --- A5: gitleaks finner en oppdiktet AWS-nøkkel i historikken.
if [[ ${CI:-} != true ]]; then
  echo "HOPPER A5 gitleaks (laster ned gitleaks; kjøres i CI)"
else
  step gitleaks gitleaks >"$tmp/gl.sh"
  d=$(repo gl-ren); echo 'x = 1' >"$d/a.py"; commit "$d" ren
  expect ok "A5 repo uten hemmeligheter godtas" "$d" "$tmp/gl.sh"

  d=$(repo gl-nokkel)
  # Oppdiktet nøkkel, satt sammen her så den ikke står som tekst i dette repoet (gitleaks).
  key="AKIA""Z7Q3MPLR5TWX2KDN"
  printf 'aws_access_key_id = "%s"\n' "$key" >"$d/config.py"; commit "$d" nokkel
  git -C "$d" rm -q config.py; commit "$d" "fjern nøkkel"
  expect fail "A5 nøkkel i en tidligere commit feiler" "$d" "$tmp/gl.sh" "aws-access-token"
fi

exit "$fail"
