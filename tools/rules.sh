#!/bin/sh
# The rules of ARCHITECTURE.md that a program can check. The limits below are what is left from before them, and may only become smaller.
set -eu
# Counts bytes, so that every Mac finds the same number.
export LC_ALL=C
cd "$(dirname "$0")/.."
LONG_LINES=180
UNMARKED=0
MOST_LINES=800
# Longer files, and how long each may still be.
LARGE='app/shell/app.blood 979
app/workspace/workspace.blood 959
app/workspace/workspace_tests.blood 870
app/connections/home_tests.blood 1193
app/structure/design_tests.blood 1057
app/settings/settings.blood 827
app/shell/commands.blood 951
app/transfer/copying.blood 909
app/connections/draw_form.blood 908
app/structure/maintain_tests.blood 817
app/session/session.blood 833'

bad=0
say() { echo "$1"; bad=1; }
# The number is only right if it is exact, so that nobody can use up what another change has saved.
limit() { [ "$2" -eq "$3" ] || say "$1: $2, and tools/rules.sh says $3. $([ "$2" -gt "$3" ] && echo "Mend the new ones." || echo "Write the smaller number there.")"; }

for f in app/*.blood; do case $f in app/main.blood|app/package.blood) ;; *) say "$f belongs in a folder of app/.";; esac; done
for f in $(find app -name '*.blood'); do
    lines=$(wc -l < "$f" | tr -d ' ')
    most=$(echo "$LARGE" | awk -v f="$f" '$1 == f { print $2 }')
    [ "$lines" -le "${most:-$MOST_LINES}" ] || say "$f has $lines lines, and may have ${most:-$MOST_LINES}. Split it."
done
painters=$(find app/ui app -name 'draw*.blood' | sort -u | xargs grep -ln 'std\.sys\.' || true)
[ -z "$painters" ] || say "These paint, so they must not reach files, networks or the clock: $painters"
# One text without parts to name, alone on its line, is no longer to read than it is.
alone='^ *((pub |priv )?const [A-Z_0-9]+: str = |[a-z_]+: )?"([^"\\$]|\\.|\$\$|\$[^{$])*",?$'
limit "Lines over 160 bytes" "$(find app -name '*.blood' ! -name package.blood -exec cat {} + | awk 'length($0) > 160' | grep -cvE "$alone" || true)" "$LONG_LINES"
limit "Items without pub or priv" "$(find app -name '*.blood' ! -name package.blood ! -name '*_tests.blood' -exec cat {} + | grep -cE '^(linear )?(fn|struct|enum|const|type) ')" "$UNMARKED"
tools/shape.py || bad=1
exit $bad
