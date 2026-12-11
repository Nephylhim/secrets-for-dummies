#!/bin/bash
# Records every demo recipe independently with asciinema (headless) then
# exports each one as a GIF with agg.
# Usage: ./record.sh [demo ...]   e.g. ./record.sh 01-md5 04-salt
# Each recording: `just -l`, pause, `cat hashes.txt`, pause, `just <recipe>`,
# pause, `cat <cracked file>`, pause.
# Demos with several attack variants (dictionary / bruteforce / mutation /
# with-pepper) get one recording per variant, named <demo>-<recipe>.

set -euo pipefail

out="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$out/../../.." && pwd)"
pause=3

# demo directory -> space-separated list of just recipes to record,
# one recording per recipe (in addition to the `just -l` intro).
declare -A recipes=(
  [01-md5]="crack bruteforce"
  [02-sha512]="crack bruteforce"
  [03-pbkdf2]="crack bruteforce"
  [04-salt]="crack mutation"
  [05-pepper]="crack crack-with-pepper"
  [06-bcrypt]="crack mutation"
)

# recipe -> cracked output file it produces, so it can be `cat`-ed after
# the recipe runs (see each demo's justfile `clean` recipe).
cracked_file_for() {
  case "$1" in
    crack) echo "cracked.txt" ;;
    bruteforce) echo "cracked-bruteforce.txt" ;;
    mutation) echo "cracked-mutation.txt" ;;
    crack-with-pepper) echo "cracked-with-pepper.txt" ;;
  esac
}

# Internal mode: runs inside the asciinema pty and simulates typing.
if [[ "${1:-}" == "--session" ]]; then
  dir="$2"; recipe="$3"; cracked="$(cracked_file_for "$recipe")"
  cd "$root/$dir"
  type_cmd() {
    printf '\033[1;32m%s\033[0m $ ' "$dir"
    for ((i = 0; i < ${#1}; i++)); do printf '%s' "${1:i:1}"; sleep 0.05; done
    sleep 0.4; printf '\n'
    bash -c "$1" || true
    sleep "$pause"
  }
  type_cmd "just -l"
  type_cmd "cat hashes.txt"
  type_cmd "just $recipe"
  type_cmd "cat $cracked"
  exit 0
fi

demos=("$@")
[[ ${#demos[@]} -eq 0 ]] && demos=("${!recipes[@]}")

# hashcat's potfile would make demos finish instantly ("already cracked"),
# so set it aside while recording and restore it afterwards.
pot="$HOME/.local/share/hashcat/hashcat.potfile"
[[ -f "$pot" ]] && mv "$pot" "$pot.bak-demo"
trap '[[ -f "$pot.bak-demo" ]] && mv -f "$pot.bak-demo" "$pot"' EXIT

for d in $(printf '%s\n' "${demos[@]}" | sort); do
  for recipe in ${recipes[$d]}; do
    name="$d-$recipe"
    echo ">>> $name"
    rm -f "$pot"
    (cd "$root/$d" && just clean >/dev/null 2>&1 || true)
    asciinema rec --headless --quiet --overwrite --window-size 110x32 \
      -c "$0 --session $d $recipe" "$out/$name.cast"
    agg --font-size 16 --idle-time-limit 3 --last-frame-duration 3 \
      "$out/$name.cast" "$out/$name.gif"
  done
done
