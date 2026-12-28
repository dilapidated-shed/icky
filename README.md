# icky

parser for ick (y-y-yacc replacement, hence the y)

ICKY turns source text into a small, semantic-neutral syntax tree. It recognizes
names, natural numbers, grouping, line comments, and the source glyphs:

    ←  →  ⇐  ⇒  =  ⌖  ↥  ↧  ·  ∘  ÷  ×  √  ²  ³  ≠  ≟  λ  ∈  ∋  −  –

`⍝` starts a comment that runs to the end of the line.

The parser preserves `ε` and `∞` as constant nouns. For example, `−∞`
contains a minus glyph followed by infinity. The downstream language
decides what each constant means.

The typed entrypoint is

    parse : String -> Either (List FatalDiagnostic) Program

Callers that want nonfatal surface-style warnings can use:

    parseWithWarnings : String -> Either (List FatalDiagnostic) ParseResult

where `ParseResult` contains the parsed `Program` and a list of
`WarningDiagnostic` values. Fatal diagnostics and warnings have structured,
closed cases and cannot be mixed; rendering them to `String` happens only at the
display boundary.

ICKY preserves glyph identity and source order. It does not decide what a glyph
means and it does not assign precedence. That belongs downstream in ICK.

## Permissive surface syntax

ICKY is not a style gate. Older keyboard-oriented spellings remain readable when
they have a safe, unambiguous ICKY alias. The parser keeps going and reports a
warning suggesting the preferred source glyph:

    =>    ⇒
    |>    ·
    %>%   ·

The preferred spelling is Unicode; the ASCII or Magrittr spelling is not an
error. `parse` discards these style warnings. `parseWithWarnings` exposes them.

Callers with explicit types must migrate. Use `List FatalDiagnostic`
for parse failures and `List WarningDiagnostic` for warnings in place of
the former unindexed `List Diagnostic`. A successful `MkExpr` now takes
leading pieces and a separate `FinalPiece`.

Aliases are token-aware rather than global text substitutions. In particular,
ICKY does not repurpose existing C operators such as `->`, `<=`, `>=`, `<<`, or
`>>` as arrow aliases. That distinction is necessary for the planned ability to
read older C-family source without changing what that source says.

## Direction and composition

Directional glyphs are introduced in explicit reverse pairs:

    ←  →
    ⇐  ⇒
    ↥  ↧

`reverseGlyph` records those pairings without assigning operational semantics.

ICKY also preserves both the composition ring `∘` and the value-first pipeline
glyph `·`. This allows downstream ICK and Idriç to define pre-composition,
post-composition, act-first application, and value-first/Magrittr-like flow
without teaching ICKY what those expressions mean.

ICKY does not infer subject and object roles, choose an application form, or
promise that every S/V/O permutation has a meaning. Application declarations,
arity, precedence, and normalization belong downstream in ICK. For now an
expression must end in a noun. Parenthesized groups obey the same rule. Newlines
separate top-level expressions.

## Type boundary

Scanner-validated names have the opaque `Name` type. Decimal recognition uses a
closed `DecimalDigit` type and a nonempty `DecimalNumeral` before producing a
natural-number value. Offsets, lines, and columns are distinct source-coordinate
types.

Successful expressions are nonempty and noun-ending by construction: an `Expr`
contains its leading pieces and a final piece that can only be a noun or an
already-valid parenthesized expression. `exprFromPieces` is the checked bridge
from an ordinary list. See [TYPE_BOUNDARY.md](TYPE_BOUNDARY.md) for the exact
boundary and the invariants deliberately left out.

Build:

    idris2 --build icky.ipkg

Tests:

    idris2 --build tests.ipkg
    idris2 --build icky-parser.ipkg
    ./build/exec/icky-tests
    IDRIS2=idris2 ./tests/check-type-boundaries.sh

The final command verifies that direct construction across the opaque-name,
decimal-digit, coordinate, diagnostic-severity, and successful-expression
boundaries is rejected by the compiler for the intended reason.

## Located compiler-consumer boundary (under qualification)

The retained typed-parser branch now has an opt-in located syntax tree and a
versioned protocol for an eventual ICK consumer. Both entrypoints use the typed diagnostics described above.

```text
./build/exec/icky-parser --identity
./build/exec/icky-parser --parse SOURCE_FILE
sh tests/check-parser-protocol.sh
```

Use the **qualified Idriç compiler** for the `idris2` command rather than
silently selecting another interpreter or backend. The command block specifies
the package entrypoint, not evidence that the source is already compiled on
the current head. The parser reads an explicitly supplied file (including
multiple lines), prints deterministic tab-separated `ICKY-LOCATED` records,
and returns nonzero for unsupported syntax or input-file failures.

[LOCATED_BOUNDARY.md](LOCATED_BOUNDARY.md) specifies source spans, nested
groups, compatibility warnings, successful-tree erasure, and the explicitly
missing GCC preprocessing/UTF-8-byte-offset/source-map integration.

**Verified previous head:** `ec5981c1256bf20f10306d49864f2e7c75e1d755` passed
pinned Idriç parser execution and independent AICI evidence validation on
[run 38138151255](https://github.com/dilapidated-shed/icky/actions/runs/38138151255).

Opt-in `--identity-v2` / `--parse-v2 SOURCE_FILE` preserve literal decimal
spelling in additional checked records without changing v1 output. See
[LOCATED_BOUNDARY.md](LOCATED_BOUNDARY.md). New source must be qualified at
its own exact head; the verified ancestor does not accept it.
Do not treat ICKY's grammar as general C or a replacement for GCC's
independently retained `gengtype` generator.

The additive [source-preserving v3 interface](SOURCE_PROTOCOL.md) binds the
actual parser input to its result, retains every input UTF-8 byte and written
numeral spelling, and adds checked byte intervals alongside character
positions. `--identity-v3` / `--parse-v3 SOURCE_FILE` select this extension;
All three versions use the mathematical records below. This prerequisite needs its own exact-head
qualification and actual ICK consumption with preprocessing and bypass
controls.

[Native package qualification](packaging/README.md) separately archives the
compiled parser, pinned runtime/boot/support/ELF material and owned/tool source
snapshots, then executes the original archive from an unrelated consumer
workspace. Source-test receipts and complete delivered-package acceptance are
separate evidence.

## Mathematical vocabulary

The independent examples from August 16 are `x ∈ A`, `A ∋ x`, `ε`,
`∞`, `−∞` and `√−1`. Membership glyphs remain distinct, as do
mathematical minus and en dash. Only names, natural numbers, constants
and valid groups can end an expression. A trailing `∈` is an error.

When updating a consumer, handle `ConstantNoun Epsilon` and
`ConstantNoun Infinity`. Earlier drafts emitted `∞` as a glyph in
nonfinal positions. It now produces a `constant` record in every position
across v1, v2 and v3. Consumers limited to the ICK subset should
reject unsupported records. No numeric interpretation is implied.

## Macaulay2 debt and thanks

The mathematical vocabulary preserved here exists for Ithon's mathematical
layer, which deliberately tries to copy Macaulay2's mathematical semantics as
closely as we can. Macaulay2 was originally written by **Dan Grayson** and
**Mike Stillman**; **David Eisenbud** later joined the project, together with
many package authors and contributors. We are benefiting directly from decades
of their mathematical and software work. All mistakes, misunderstandings,
simplifications, incompatibilities, and bad implementations in ICKY or Ithon
are ours, not Macaulay2's.

Study, thank, and support Macaulay2:

- project: https://macaulay2.com/
- source: https://github.com/Macaulay2/M2
- citation: https://github.com/Macaulay2/M2/blob/stable/CITATION.cff
- copyright and GPL notice:
  https://github.com/Macaulay2/M2/blob/stable/README.md#copyright

The parser implements its own syntax. Preserve the upstream attribution,
copyright and license notices if reusing Macaulay2 source.

The discussion and implementation plan for this work were developed with
OpenAI's ChatGPT: https://openai.com/. Thanks are due to the OpenAI researchers
and engineers who made that possible. All project-specific errors remain ours.

`ε` is also reserved in acknowledgement of **Abraham Robinson** and nonstandard
analysis. ICKY gives it no semantics. A Robinson infinitesimal must not be
silently identified with a nilpotent dual-number element satisfying `ε² = 0`;
those are separate mathematical constructions for downstream design.
