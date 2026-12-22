#!/usr/bin/env bash
# Copy the roadmap list from docs/adr/ROADMAP.md into README.md.
# Both files mark the list with <!-- roadmap:start --> and <!-- roadmap:end -->.
# Links in ROADMAP.md are relative to docs/adr/; they are rewritten for the README.
# Usage: sync-roadmap.sh [--check]   (--check: exit 1 if README is out of date)
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
roadmap="$root/docs/adr/ROADMAP.md"
readme="$root/README.md"
start='<!-- roadmap:start -->'
end='<!-- roadmap:end -->'

for f in "$roadmap" "$readme"; do
  grep -qxF "$start" "$f" && grep -qxF "$end" "$f" || {
    echo "sync-roadmap: $f lacks $start / $end markers" >&2; exit 2; }
done

# Body between the markers, with relative links (not http, #, or /) prefixed by docs/adr/.
body="$(awk -v s="$start" -v e="$end" '$0==e{f=0} f{print} $0==s{f=1}' "$roadmap" |
  sed -E 's#\]\((\.\/)?([^)h#/][^)]*|h[^t][^)]*|ht[^t][^)]*)\)#](docs/adr/\2)#g')"

new="$(BODY="$body" awk -v s="$start" -v e="$end" '
  $0==s {print; print ENVIRON["BODY"]; skip=1; next}
  $0==e {skip=0}
  !skip {print}' "$readme")"

if [[ "${1:-}" == "--check" ]]; then
  [[ "$new" == "$(cat "$readme")" ]] || { echo "sync-roadmap: README.md is out of date; run scripts/sync-roadmap.sh" >&2; exit 1; }
  exit 0
fi

printf '%s\n' "$new" > "$readme"
