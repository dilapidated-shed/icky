#!/bin/sh
# Strict execution qualification for the actual built ICKY parser.
set -eu

project=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
parser=${ICKY_PARSER:-$project/build/exec/icky-parser}
test -x "$parser" || {
  printf 'ICKY parser is not built: %s\n' "$parser" >&2
  exit 1
}
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT HUP INT TERM

printf 'ICKY-LOCATED\t1\tchar-offset\n' > "$scratch/identity.expected"
"$parser" --identity > "$scratch/identity.actual"
cmp "$scratch/identity.expected" "$scratch/identity.actual"

printf '← image' > "$scratch/valid source"
cat > "$scratch/valid.expected" <<'END_EXPECTED'
ICKY-LOCATED	1	char-offset
ok	1
expr	0	0	1	1	7	1	8
glyph	0.0	0	1	1	1	1	2	←
name	0.1	2	1	3	7	1	8	image
END_EXPECTED
"$parser" --parse "$scratch/valid source" > "$scratch/valid.actual"
cmp "$scratch/valid.expected" "$scratch/valid.actual"


printf 'ICKY-LOCATED\t2\tchar-offset\n' > "$scratch/identity-v2.expected"
"$parser" --identity-v2 > "$scratch/identity-v2.actual"
cmp "$scratch/identity-v2.expected" "$scratch/identity-v2.actual"

# Unicode glyph before an octal-looking C literal:
# ICKY's Nat is ten, but the source spelling 010 must remain recoverable.
printf '← 010' > "$scratch/leading-zero"
cat > "$scratch/leading-zero.expected" <<'END_NUMERAL'
ICKY-LOCATED	2	char-offset
ok	1
expr	0	0	1	1	5	1	6
glyph	0.0	0	1	1	1	1	2	←
natural	0.1	2	1	3	5	1	6	10
spelling	0.1	2	1	3	5	1	6	010
END_NUMERAL
"$parser" --parse-v2 "$scratch/leading-zero" > "$scratch/leading-zero.actual"
cmp "$scratch/leading-zero.expected" "$scratch/leading-zero.actual"

printf 'image |> resize' > "$scratch/alias"
cat > "$scratch/alias.expected" <<'END_ALIAS'
ICKY-LOCATED	1	char-offset
ok	1
expr	0	0	1	1	15	1	16
name	0.0	0	1	1	5	1	6	image
glyph	0.1	6	1	7	8	1	9	·
name	0.2	9	1	10	15	1	16	resize
warning	6	1	7	8	1	9	ascii-pipeline
END_ALIAS
"$parser" --parse "$scratch/alias" > "$scratch/alias.actual"
cmp "$scratch/alias.expected" "$scratch/alias.actual"

# Each of the six August examples occupies its own expression. The last
# line also exercises a constant before a glyph and inside a final group.
# Freeze the expected tree independently of the parser and its wrappers.
printf 'x ∈ A\nA ∋ x\nε\n∞\n−∞\n√−1\nε ∈ (−∞)' > "$scratch/math"
cat > "$scratch/math.rows" <<'END_MATH'
ok	7
expr	0	0	1	1	5	1	6
name	0.0	0	1	1	1	1	2	x
glyph	0.1	2	1	3	3	1	4	∈
name	0.2	4	1	5	5	1	6	A
expr	1	6	2	1	11	2	6
name	1.0	6	2	1	7	2	2	A
glyph	1.1	8	2	3	9	2	4	∋
name	1.2	10	2	5	11	2	6	x
expr	2	12	3	1	13	3	2
constant	2.0	12	3	1	13	3	2	ε
expr	3	14	4	1	15	4	2
constant	3.0	14	4	1	15	4	2	∞
expr	4	16	5	1	18	5	3
glyph	4.0	16	5	1	17	5	2	−
constant	4.1	17	5	2	18	5	3	∞
expr	5	19	6	1	22	6	4
glyph	5.0	19	6	1	20	6	2	√
glyph	5.1	20	6	2	21	6	3	−
natural	5.2	21	6	3	22	6	4	1
expr	6	23	7	1	31	7	9
constant	6.0	23	7	1	24	7	2	ε
glyph	6.1	25	7	3	26	7	4	∈
group	6.2	27	7	5	31	7	9
expr	6.2	28	7	6	30	7	8
glyph	6.2.0	28	7	6	29	7	7	−
constant	6.2.1	29	7	7	30	7	8	∞
END_MATH
cat "$scratch/identity.expected" "$scratch/math.rows" > "$scratch/math.expected"
"$parser" --parse "$scratch/math" > "$scratch/math.actual"
cmp "$scratch/math.expected" "$scratch/math.actual"

cat "$scratch/identity-v2.expected" "$scratch/math.rows" > "$scratch/math-v2.expected"
printf 'spelling\t5.2\t21\t6\t3\t22\t6\t4\t1\n' >> "$scratch/math-v2.expected"
"$parser" --parse-v2 "$scratch/math" > "$scratch/math-v2.actual"
cmp "$scratch/math-v2.expected" "$scratch/math-v2.actual"

"$parser" --parse-v3 "$scratch/math" > "$scratch/math-v3.actual"
cmp "$project/packaging/v3-math.expected" "$scratch/math-v3.actual"
printf 'ICKY math: exact August trees and grouped constants in v1/v2/v3 PASS\n'

# A real operator in the final position still fails at the EOF point.
printf 'ε ∈' > "$scratch/math-invalid"
cat > "$scratch/math-invalid.expected" <<'END_MATH_ERROR'
ICKY-LOCATED	3	char-and-utf8-byte-offset
source	3	6	ceb520e28888
error	1
END_MATH_ERROR
printf 'fatal\t3\t1\t4\t3\t1\t4\t6\t6\texpression-must-end-in-noun\t\n' >> "$scratch/math-invalid.expected"
status=0
"$parser" --parse-v3 "$scratch/math-invalid" > "$scratch/math-invalid.actual" || status=$?
test "$status" -eq 1 || {
  printf 'ICKY trailing membership glyph returned %s, expected 1\n' "$status" >&2
  exit 1
}
cmp "$scratch/math-invalid.expected" "$scratch/math-invalid.actual"
printf 'ICKY math: trailing membership glyph refused at EOF PASS\n'

printf 'image -> resize' > "$scratch/invalid"
if "$parser" --parse "$scratch/invalid" > "$scratch/invalid.actual"; then
  printf 'ICKY accepted a C arrow outside its grammar\n' >&2
  exit 1
fi
grep -F 'ICKY-LOCATED' "$scratch/invalid.actual" >/dev/null
grep -F 'error' "$scratch/invalid.actual" >/dev/null
grep -F 'fatal' "$scratch/invalid.actual" >/dev/null
if grep -F 'ok' "$scratch/invalid.actual" >/dev/null; then
  printf 'ICKY printed successful records after rejecting input\n' >&2
  exit 1
fi

if "$parser" --parse "$scratch/does-not-exist" > "$scratch/missing.actual"; then
  printf 'ICKY accepted a missing source path\n' >&2
  exit 1
fi
grep -F 'io-error' "$scratch/missing.actual" >/dev/null

printf 'ICKY parser protocol: identity, UTF-8, warning and rejection PASS\n'
printf 'ICKY parser v2: written numeral and Unicode character spans PASS\n'
