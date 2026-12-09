#!/usr/bin/env bats
# shellcheck disable=SC2154,SC2016
# Tests for bin-gate/.local/bin/comment-lint.py
#
# Harness traps: every fixture runs from its own folder on relative paths, so a
# random temporary path cannot carry an RC or NC marker into the output. The first
# run on an empty grammar cache downloads the tree-sitter libraries.

bats_require_minimum_version 1.5.0

SCRIPT="${COMMENT_LINT:-$BATS_TEST_DIRNAME/../../../bin-gate/.local/bin/comment-lint.py}"

setup() {
  cd "$BATS_TEST_TMPDIR" || return 1
}

# ─── helpers ────────────────────────────────────────────────────────────────

_lint() {
  run --separate-stderr "$SCRIPT" "$@"
}

_file() {
  mkdir -p "$(dirname "$1")"
  command cat >"$1"
}

_expect() {
  local expected
  expected=$(command cat)
  [ "$output" = "$expected" ] || {
    printf 'expected:\n%s\ngot:\n%s\n' "$expected" "$output"
    return 1
  }
}

_reads() {
  _file case.sh
  _lint case.sh
  if [ "$status" -ne 1 ] || [ "$output" != "$1" ] || [[ $stderr == *unreliable* ]]; then
    printf 'status %s\noutput:\n%s\nstderr:\n%s\n' "$status" "$output" "$stderr"
    return 1
  fi
}

# ─── trap corpus ────────────────────────────────────────────────────────────

@test "bash: expansions, heredocs, substitutions and strings are not comments" {
  _file hard.sh <<'FIXTURE'
echo "# NC1"
echo '# NC2'
v=${path#NC3}
n=${#NC4[@]}
echo $# NC5=x
url=http://host/page#NC6
cat <<EOF
# NC7
EOF
cat <<'END'
# NC8
END
x=$(date # RC1
)
y="$(date # RC2
)"
case $x in \#NC9*) ;; esac
echo a#NC10
# RC3
true # RC4
z="multi
# NC11
line"
w=$'it\'s # NC12'
echo `date # RC5
`
arr=( a # RC6
  b )
# RC7 \
echo NC13
FIXTURE
  _lint hard.sh
  [ "$status" -eq 1 ]
  _expect <<'OUT'
hard.sh:13: candidate: # RC1
hard.sh:15: candidate: # RC2
hard.sh:19: candidate: # RC3
hard.sh:20: candidate: # RC4
hard.sh:25: candidate: # RC5
hard.sh:27: candidate: # RC6
hard.sh:29: candidate: # RC7 \
OUT
}

@test "bash: an arithmetic base prefix is no comment" {
  _file base.sh <<'FIXTURE'
((10#$x > y)) && true
FIXTURE
  _lint base.sh
  [ "$status" -eq 0 ]
  [ -z "$output" ]
  [[ $stderr != *"unreliable"* ]]
}

@test "python: strings, f-strings and raw strings are not comments" {
  _file hard.py <<'FIXTURE'
a = "# NC1"
b = '# NC2'
c = """
# NC3
"""
d = f"{a} # NC4"
e = f"{'#NC5'}"
f = r"\# NC6"
# RC1
g = 1  # RC2
h = (1,  # RC3
     2)
FIXTURE
  _lint hard.py
  [ "$status" -eq 1 ]
  _expect <<'OUT'
hard.py:9: candidate: # RC1
hard.py:10: candidate: # RC2
hard.py:11: candidate: # RC3
OUT
}

@test "r: raw strings, backticks and multiline strings are not comments" {
  _file hard.R <<'FIXTURE'
a <- "# NC1"
b <- '# NC2'
c <- r"(# NC3)"
d <- r"---{
# NC4
}---"
`x#NC5` <- 1
e <- "multi
# NC6
line"
# RC1
f <- 1 # RC2
h <- x |> y(\(z) z) # RC4
i <- "\"# NC7"
FIXTURE
  _lint hard.R
  [ "$status" -eq 1 ]
  _expect <<'OUT'
hard.R:11: candidate: # RC1
hard.R:12: candidate: # RC2
hard.R:13: candidate: # RC4
OUT
}

@test "rust: raw strings, char literals and nested block comments" {
  _file hard.rs <<'FIXTURE'
fn main<'a>(x: &'a str) { // RC1
    let a = "// NC1";
    let b = r#"/* NC2 " // NC3 */"#;
    let c = '"'; // RC2
    /* outer /* inner RC3 */ still RC4 */
    let d = b"// NC4";
    let e = "multi
// NC5";
}
FIXTURE
  _lint hard.rs
  [ "$status" -eq 1 ]
  _expect <<'OUT'
hard.rs:1: candidate: // RC1
hard.rs:4: candidate: // RC2
hard.rs:5: candidate: /* outer /* inner RC3 */ still RC4 */
OUT
}

@test "lua: long brackets hold both strings and comments" {
  _file hard.lua <<'FIXTURE'
local a = "-- NC1"
local b = [[
-- NC2
]]
local c = [==[ ]] -- NC3 ]==]
-- RC1
local d = 1 -- RC2
--[[ RC3
RC4 ]]
--[==[ RC5 ]] RC6 ]==]
local e = '\' -- NC4'
FIXTURE
  _lint hard.lua
  [ "$status" -eq 1 ]
  _expect <<'OUT'
hard.lua:6: candidate: -- RC1
hard.lua:7: candidate: -- RC2
hard.lua:8-9: candidate: --[[ RC3
hard.lua:10: candidate: --[==[ RC5 ]] RC6 ]==]
OUT
}

@test "sql: block comments are found and dollar quoting is not one" {
  _file hard.sql <<'FIXTURE'
SELECT '-- NC1' AS a, "b--NC2" AS b, 'it''s -- NC3'
FROM t -- RC1
/* RC2
RC3 */
WHERE x = $$ -- NC4 $$;
SELECT 1 - -1; -- RC4
FIXTURE
  _lint hard.sql
  [ "$status" -eq 1 ]
  _expect <<'OUT'
hard.sql:2: candidate: -- RC1
hard.sql:3-4: candidate: /* RC2
hard.sql:6: candidate: -- RC4
OUT
}

@test "javascript: strings, templates and regex literals are not comments" {
  _file hard.js <<'FIXTURE'
const a = "http://NC1";
const b = '/* NC2 */';
const c = `x // NC3 ${1 + 1} /* NC4 */`;
const d = /\/\/ NC5/;
const e = /[/*] NC6/;
const f = 4 / 2 / 1; // RC1
/* RC2 */
const g = `${ h /* RC3 */ }`;
const i = x => /ab+c\/*NC7/.test(x);
FIXTURE
  _lint hard.js
  [ "$status" -eq 1 ]
  _expect <<'OUT'
hard.js:6: candidate: // RC1
hard.js:7: candidate: /* RC2 */
hard.js:8: candidate: /* RC3 */
OUT
}

@test "typescript: the same traps with types" {
  _file hard.ts <<'FIXTURE'
const a: string = "http://NC1";
const b = `x // NC2`;
const c = /\/\/ NC3/;
// RC1
interface I { x: number /* RC2 */ }
function f<T>(y: T): T { return y } // RC3
FIXTURE
  _lint hard.ts
  [ "$status" -eq 1 ]
  _expect <<'OUT'
hard.ts:4: candidate: // RC1
hard.ts:5: candidate: /* RC2 */
hard.ts:6: candidate: // RC3
OUT
}

@test "css: url() and strings are not comments, nor is a double slash" {
  _file hard.css <<'FIXTURE'
a::after { content: "/* NC1 */"; }
b { background: url(http://host//NC2.png); }
/* RC1 */
c { color: red; /* RC2 */ }
@media screen { /* RC3 */ }
d { x: y } // NC3
FIXTURE
  _lint hard.css
  [ "$status" -eq 1 ]
  _expect <<'OUT'
hard.css:3: candidate: /* RC1 */
hard.css:4: candidate: /* RC2 */
hard.css:5: candidate: /* RC3 */
OUT
}

@test "scss: every comment is found, by postcss-scss where the grammar fails" {
  _file hard.scss <<'FIXTURE'
a::after { content: "// NC1"; }
b { background: url(http://host//NC2.png); }
$u: "http://NC3";
// RC1
c { color: red; // RC2
}
/* RC3 */
d { width: calc(100% / 2); } // RC4
e { f: #{"// NC4"}; }
g { h: url(a/*NC5*/b), url("http://NC6//x"); }
FIXTURE
  _lint hard.scss
  [ "$status" -eq 1 ]
  [[ $stderr != *"unreliable"* ]]
  _expect <<'OUT'
hard.scss:4: candidate: // RC1
hard.scss:5: candidate: // RC2
hard.scss:7: candidate: /* RC3 */
hard.scss:8: candidate: // RC4
OUT
}

@test "typst: urls, raw text and nested block comments" {
  _file hard.typ <<'FIXTURE'
#let a = "// NC1"
See https://host/NC2 for details.
`// NC3`
```
// NC4
```
// RC1
#let b = 1 // RC2
/* RC3 /* RC4 */ RC5 */
FIXTURE
  _lint hard.typ
  [ "$status" -eq 1 ]
  _expect <<'OUT'
hard.typ:7: candidate: // RC1
hard.typ:8: candidate: // RC2
hard.typ:9: candidate: /* RC3 /* RC4 */ RC5 */
OUT
}

@test "perl: substitutions, array lengths, heredocs and POD" {
  _file hard.pl <<'FIXTURE'
my $a = "# NC1";
my $n = $#NC2;
$x =~ s#NC3#b#g;
my @w = (1); # RC1
# RC2
$x =~ m/ # NC4 /;
my $h = <<~END;
  # NC5
  END
=pod

RC3 pod

=cut
FIXTURE
  _lint hard.pl
  [ "$status" -eq 1 ]
  _expect <<'OUT'
hard.pl:4: candidate: # RC1
hard.pl:5: candidate: # RC2
hard.pl:10-14: candidate: =pod
OUT
}

@test "yaml and toml, named: block scalars and multiline strings are not comments" {
  _file hard.yaml <<'FIXTURE'
a: "# NC1"
b: x#NC2
c: x # RC1
d: |
  # NC3
  echo
e: >-
  text # NC4
# RC2
f: 'it''s # NC5'
g: [1, 2] # RC3
h: http://host/#NC6
FIXTURE
  _file hard.toml <<'FIXTURE'
a = "# NC1"
b = '# NC2'
c = """
# NC3
"""
# RC1
d = 1 # RC2
"e#NC4" = [ 1, # RC3
  2 ]
FIXTURE
  _lint hard.yaml hard.toml
  [ "$status" -eq 1 ]
  _expect <<'OUT'
hard.yaml:3: candidate: # RC1
hard.yaml:9: candidate: # RC2
hard.yaml:11: candidate: # RC3
hard.toml:6: candidate: # RC1
hard.toml:7: candidate: # RC2
hard.toml:8: candidate: # RC3
OUT
}

@test "jsonc, named: comments and trailing commas" {
  _file settings.json <<'FIXTURE'
{
  // RC1
  "a": "// NC1",
  "b": [1,], /* RC2 */
}
FIXTURE
  _lint settings.json
  [ "$status" -eq 1 ]
  _expect <<'OUT'
settings.json:2: candidate: // RC1
settings.json:4: candidate: /* RC2 */
OUT
}

# ─── shell the grammar cannot read ──────────────────────────────────────────

@test "shfmt reads an arithmetic base prefix before an expansion" {
  _reads 'case.sh:2: candidate: # RC' <<'FIXTURE'
((10#$x > 10#$y))
true # RC
FIXTURE
}

@test "shfmt reads a regex match inside a parenthesised test" {
  _reads 'case.sh:2: candidate: # RC' <<'FIXTURE'
[[ ($a == x && $a =~ $re) ]]
true # RC
FIXTURE
}

@test "shfmt reads a parenthesis before an expansion in an alternate value" {
  _reads 'case.sh:2: candidate: # RC' <<'FIXTURE'
echo "${T:+ (type: $T)}"
true # RC
FIXTURE
}

@test "shfmt reads a case pattern of two quoted segments" {
  _reads 'case.sh:3: candidate: # RC' <<'FIXTURE'
case $c in
*" a "*" b "*) ;;
*) true ;; # RC
esac
FIXTURE
}

@test "shfmt reads a heredoc inside a substitution" {
  _reads 'case.sh:6: candidate: # RC' <<'FIXTURE'
s=$(
  cat <<EOF
\$s = x (New-TimeSpan -Minutes 15) -M y # NC
EOF
)
true # RC
FIXTURE
}

@test "shfmt fallback: comments are classified and positioned as the grammar would" {
  _file f.sh <<'FIXTURE'
#!/usr/bin/env bash
# tool: does a thing.

# shellcheck disable=SC2086
echo "é ${T:+ (é: $T)}" # RC1
x=`date # RC2`
### Part ----
((10#$x))
FIXTURE
  _lint f.sh
  [ "$status" -eq 1 ]
  _expect <<'OUT'
f.sh:1: allowed (shebang): #!/usr/bin/env bash
f.sh:2: allowed (file header): # tool: does a thing.
f.sh:4: allowed (directive): # shellcheck disable=SC2086
f.sh:5: candidate: # RC1
f.sh:6: candidate: # RC2
f.sh:7: allowed (section header): ### Part ----
OUT
}

@test "shfmt fallback: a bats suite and a qmd chunk" {
  printf '@%s "x" {\n  ((10#$a)) # RC1\n}\n' test >t.bats
  _file c.qmd <<'FIXTURE'
Text.

```{bash}
((10#$a)) # RC2
```
FIXTURE
  _lint t.bats c.qmd
  [ "$status" -eq 1 ]
  [[ $stderr != *"unreliable"* ]]
  _expect <<'OUT'
t.bats:2: candidate: # RC1
c.qmd:4: candidate: # RC2
OUT
}

@test "shfmt fallback is refused on a comment ending in a backslash, a carriage return or a syntax error" {
  printf '((10#$a))\n# c \\\ntrue\n' >back.sh
  printf '((10#$a))\r\ntrue\r\n' >cr.sh
  printf '((10#$a))\nif true; then\n' >open.sh
  _lint back.sh cr.sh open.sh
  [ "$status" -eq 2 ]
  [[ $stderr == *"unreliable: back.sh: parse error"* ]]
  [[ $stderr == *"unreliable: cr.sh: parse error"* ]]
  [[ $stderr == *"unreliable: open.sh: parse error"* ]]
}

@test "shfmt fallback is refused on a hash that bash keeps in the word" {
  local fixture n=0
  for fixture in 'echo $(v)#1' 'echo $((1+1))#a' 'echo $[1+1]#a' 'echo `v`#1' \
    "echo \$'a'#1" 'cat <(v)#1' 'a=(x)#y' 'echo $(v)\\\n#1' 'echo $\\\n#'; do
    n=$((n + 1))
    printf '((10#$a))\n%b\n' "$fixture" >"g$n.sh"
    _lint "g$n.sh"
    [ "$status" -eq 2 ] || {
      printf 'not refused: %s\n%s\n' "$fixture" "$output"
      return 1
    }
  done
  _pair sh '((10#$a))\necho $(v)#1\n' '((10#$a))\necho $(v)\n'
  [ "$status" -eq 2 ]
}

@test "shfmt fallback is refused on a comment shfmt cuts short or on a NUL byte" {
  printf '((10#$a))\nx=`echo a # z\\$;`\n' >tick.sh
  printf '((10#$a))\necho # a\0bc\n' >nul.sh
  printf '((10#$a))\necho x \\\0\n# c\n' >joined.sh
  _lint tick.sh nul.sh joined.sh
  [ "$status" -eq 2 ]
  [[ $stderr == *"unreliable: tick.sh: parse error"* ]]
  [[ $stderr == *"unreliable: nul.sh: parse error"* ]]
  [[ $stderr == *"unreliable: joined.sh: parse error"* ]]
}

@test "shfmt fallback: a comment after a metacharacter or a continued blank is listed" {
  _file case.sh <<'FIXTURE'
((10#$a));# RC1
true &&# RC2
true
z=$(# RC3
true)
echo a \
# RC4
FIXTURE
  _lint case.sh
  [ "$status" -eq 1 ]
  _expect <<'OUT'
case.sh:1: candidate: # RC1
case.sh:2: candidate: # RC2
case.sh:4: candidate: # RC3
case.sh:7: candidate: # RC4
OUT
}

@test "shfmt fallback: without shfmt the grammar error stands" {
  mkdir bin
  ln -s "$(command -v uv)" bin/uv
  printf '((10#$a))\n' >a.sh
  run --separate-stderr env UV_CACHE_DIR="$(uv cache dir)" PATH="$PWD/bin" "$SCRIPT" a.sh
  [ "$status" -eq 2 ]
  [[ $stderr == *"unreliable: a.sh: parse error at line 1"* ]]
}

@test "verify: shell read by shfmt keeps the tree when only comments go" {
  _pair sh '# a\n((10#$x)) # b\nf() { # c\n  echo "${T:+ (t: $T)}"\n}\n' '((10#$x))\nf() {\n  echo "${T:+ (t: $T)}"\n}\n'
  [ "$status" -eq 0 ]
  _pair sh '((10#$x)) # a\n' '((10#$x))\n'
  [ "$status" -eq 0 ]
}

@test "verify: shell read by shfmt drops comments wherever its tree holds them" {
  _pair sh '((10#$x))\nif a; # 1\nthen b\n# 2\nelif c\n# 3\nthen d\n# 4\nelse e\n# 5\nfi\n' '((10#$x))\nif a;\nthen b\nelif c\nthen d\nelse e\nfi\n'
  [ "$status" -eq 0 ]
  _pair sh '((10#$x))\nwhile a\n# 1\ndo b\n# 2\ndone\nfor i in 1; do # 3\n  b\n# 4\ndone\n' '((10#$x))\nwhile a\ndo b\ndone\nfor i in 1; do\n  b\ndone\n'
  [ "$status" -eq 0 ]
  _pair sh '((10#$x))\ncase $a in # 1\n# 2\nb) c ;; # 3\n# 4\nesac\n' '((10#$x))\ncase $a in\nb) c ;;\nesac\n'
  [ "$status" -eq 0 ]
  _pair sh '((10#$x))\ny=( # 1\n  a # 2\n  # 3\n)\nz=$(\n  b # 4\n  # 5\n)\n(\n  c\n  # 6\n)\n{\n  d\n  # 7\n}\ne | # 8\n  f &&\n  # 9\n  g\n' '((10#$x))\ny=(\n  a\n)\nz=$(\n  b\n)\n(\n  c\n)\n{\n  d\n}\ne |\n  f &&\n  g\n'
  [ "$status" -eq 0 ]
}

@test "verify: shell read by shfmt reports a code change" {
  _pair sh '((10#$x > 1)) # a\n' '((10#$x > 2))\n'
  [ "$status" -eq 1 ]
  [[ $output == *"differs: the code changed"* ]]
  _pair sh "((10#\$x))\necho 'a b'\n" "((10#\$x))\necho 'a  b'\n"
  [ "$status" -eq 1 ]
  _pair sh '((10#$x))\ncat <<E\n# k\nE\n' '((10#$x))\ncat <<E\nE\n'
  [ "$status" -eq 1 ]
  _pair sh '((10#$x))\na &\nb\n' '((10#$x))\na\nb\n'
  [ "$status" -eq 1 ]
}

@test "verify: shell read by shfmt reports a change inside a slice" {
  _pair sh '((10#$x))\necho ${a:1}\n' '((10#$x))\necho ${a:4}\n'
  [ "$status" -eq 1 ]
  _pair sh '((10#$x))\necho "${@:2}"\n' '((10#$x))\necho "${@}"\n'
  [ "$status" -eq 1 ]
  _pair sh '((10#$x))\necho ${a:1:2}\n' '((10#$x))\necho ${a:1:3}\n'
  [ "$status" -eq 1 ]
}

@test "verify: shell read by shfmt tells an empty in list from no list" {
  _pair sh '((10#$x))\nfor a; do b; done\n' '((10#$x))\nfor a in; do b; done\n'
  [ "$status" -eq 1 ]
  _pair sh '((10#$x))\nselect a; do b; done\n' '((10#$x))\nselect a in; do b; done\n'
  [ "$status" -eq 1 ]
}

@test "shfmt fallback: a comment inside a slice is listed" {
  _reads 'case.sh:3: candidate: # RC' <<'FIXTURE'
((10#$x))
echo ${a:$(
echo 1 # RC
)}
FIXTURE
}

@test "verify: shfmt reads both versions as soon as the grammar rejects one" {
  _pair sh '((10#$a))\n' 'true\n# c \\\n'
  [ "$status" -eq 2 ]
  [[ $output == *"shfmt cannot read the unit at line 1"* ]]
}

@test "verify: shell read by shfmt reports whitespace its tree does not hold" {
  local pair
  for pair in 'm[a-b]=1|m[a - b]=1' 'x=([3]=4)|x=([3]= 4)' 'x=(2 [3]=4)|x=(2[3]=4)' \
    'x=([3]=4)|x=([3] =4)' 'echo ${m[a]}|echo ${m[ a ]}'; do
    _pair sh "((10#\$x))\n${pair%|*}\n" "((10#\$x))\n${pair#*|}\n"
    [ "$status" -eq 1 ] || {
      printf 'not reported: %s\n%s\n' "$pair" "$output"
      return 1
    }
  done
}

@test "verify: shell read by shfmt protects directives and the file header" {
  _pair sh '# shellcheck disable=SC2086\n((10#$a))\n' '((10#$a))\n'
  [ "$status" -eq 1 ]
  [[ $output == *"removed or edited (1): # shellcheck disable=SC2086"* ]]
  _pair sh '# shellcheck disable=SC2086\n((10#$a))\necho $b\n' '((10#$a))\n# shellcheck disable=SC2086\necho $b\n'
  [ "$status" -eq 1 ]
  [[ $output == *"differs: moved (1): # shellcheck disable=SC2086"* ]]
  _pair sh '# why\n# shellcheck disable=SC2086\n((10#$a)) # b\n' '# shellcheck disable=SC2086\n((10#$a))\n'
  [ "$status" -eq 0 ]
  _pair sh '#!/bin/sh\n# tool: does a thing.\n((10#$a))\n' '#!/bin/sh\n((10#$a))\n'
  [ "$status" -eq 1 ]
}

@test "postcss-scss reads the constructs the scss grammar rejects" {
  _file p.scss <<'FIXTURE'
/*-- scss:defaults --*/
$y: red !default;
// CODE -----------------------------------------------------
a { --x: #{$y}; width: calc(100vh / #{$z}); } // RC1
b { content: "é"; } /* RC2 */
FIXTURE
  _lint p.scss
  [ "$status" -eq 1 ]
  [[ $stderr != *"unreliable"* ]]
  _expect <<'OUT'
p.scss:1: allowed (directive): /*-- scss:defaults --*/
p.scss:3: allowed (section header): // CODE -----------------------------------------------------
p.scss:4: candidate: // RC1
p.scss:5: candidate: /* RC2 */
OUT
}

@test "postcss-scss fallback is refused on a comment its tree folds into code, a BOM or a syntax error" {
  local fixture n=0
  for fixture in 'a { --x: a /* b */ c; }' 'a { --x: a // b\n; }' '$m: (a: 1, // b\n  c: 2);' \
    '@include f(1px // b\n);' '@if $a == 1 // b\n{ c: d; }' 'a /* b */ .c { d: e; }' 'a {' \
    'a { b: red/*c*/blue; }' 'a/*b*/c { d: e; }' '@media screen/*b*/and (min-width: 1px) { a { c: d; } }' \
    'a { b: #{1 /* c */ + 2}; }' '.a-#{/* b */1} { c: d; }' 'a { b: myurl(1/*c*/2); }' \
    'a { b: url("x"/*c*/); }' 'a { b: url(x /* c */); }' 'a { b: url($y // c\n); }'; do
    n=$((n + 1))
    printf '$y: red !default;\n%b\n' "$fixture" >"r$n.scss"
    _lint "r$n.scss"
    [ "$status" -eq 2 ] && [[ $stderr == *"unreliable: r$n.scss: parse error"* ]] || {
      printf 'not refused: %s\n%s\n%s\n' "$fixture" "$output" "$stderr"
      return 1
    }
  done
  printf '\xef\xbb\xbf$y: red !default;\n// c\n' >bom.scss
  _lint bom.scss
  [ "$status" -eq 2 ]
}

@test "postcss-scss fallback: without node the grammar error stands" {
  mkdir bin
  ln -s "$(command -v uv)" bin/uv
  printf '$y: red !default;\n' >a.scss
  run --separate-stderr env UV_CACHE_DIR="$(uv cache dir)" PATH="$PWD/bin" "$SCRIPT" a.scss
  [ "$status" -eq 2 ]
  [[ $stderr == *"unreliable: a.scss: parse error at line 1"* ]]
}

@test "verify: scss read by postcss-scss keeps the tree when only comments go" {
  _pair scss '/*-- scss:defaults --*/\n$y: red !default; // a\n/* b */\na { --x: #{$y}; } // c\n' '/*-- scss:defaults --*/\n$y: red !default;\na { --x: #{$y}; }\n'
  [ "$status" -eq 0 ]
}

@test "verify: scss read by postcss-scss reports a code change and a removed directive" {
  _pair scss '$y: red !default; // a\n' '$y: blue !default;\n'
  [ "$status" -eq 1 ]
  [[ $output == *"differs: the code changed"* ]]
  _pair scss '$y: red !default;\na .b { c: d; }\n' '$y: red !default;\na.b { c: d; }\n'
  [ "$status" -eq 1 ]
  _pair scss '/*-- scss:defaults --*/\n$y: red !default;\n' '$y: red !default;\n'
  [ "$status" -eq 1 ]
  [[ $output == *"removed or edited (1): /*-- scss:defaults --*/"* ]]
}

@test "verify: postcss-scss reads both versions as soon as the grammar rejects one" {
  _pair scss '$y: red !default;\n' 'a { --x: a /* b */ c; }\n'
  [ "$status" -eq 2 ]
  [[ $output == *"postcss-scss cannot read the unit at line 1"* ]]
}

@test "verify: postcss-scss refuses a loud comment holding an interpolation, which Sass does not end at its first */" {
  _pair scss '$y: red !default;\na {\n  /* #{1 // */ x {\n  } color: red; /* */\n}\n' '$y: red !default;\na {\n   x {\n  } color: red; \n}\n'
  [ "$status" -eq 2 ]
  printf '$y: red !default;\n/* v#{$y} */\n' >i.scss
  _lint i.scss
  [ "$status" -eq 2 ]
  [[ $stderr == *"unreliable: i.scss: parse error"* ]]
}

# ─── qmd ────────────────────────────────────────────────────────────────────

@test "qmd: executable and raw blocks count, display blocks do not" {
  _file hard.qmd <<'FIXTURE'
---
title: x # RC1
---

# Heading NC1

```{r}
#| label: a
x <- 1 # RC2
```

```r
y <- 2 # NC2
```

::: {.callout-note}
```{python}
# RC3
```
:::

```{=typst}
// RC4
```

``` {.python}
# NC3
```

```{{r}}
# NC4
```

````markdown
```{r}
# NC5
```
````

- item

  ```{python}
  if True:
      pass  # RC5
  ```

> ```{r}
> # RC6
> y <- 1
> ```

  ```{python}
  x = 1  # RC7
  ```
FIXTURE
  _lint hard.qmd
  [ "$status" -eq 1 ]
  [[ $stderr != *"unreliable"* ]]
  _expect <<'OUT'
hard.qmd:2: candidate: # RC1
hard.qmd:8: allowed (directive): #| label: a
hard.qmd:9: candidate: # RC2
hard.qmd:18: candidate: # RC3
hard.qmd:23: candidate: // RC4
hard.qmd:44: candidate: # RC5
hard.qmd:48: candidate: # RC6
hard.qmd:53: candidate: # RC7
OUT
}

@test "qmd: a chunk in a language without a grammar is named" {
  _file a.qmd <<'FIXTURE'
```{stata}
* note
```
FIXTURE
  _lint a.qmd
  [ "$status" -eq 2 ]
  [[ $stderr == *'unknown chunk language `stata` at line 1'* ]]
}

# ─── allowed forms ──────────────────────────────────────────────────────────

@test "section headers: titled trailing rule, bare rule and three-line banner" {
  _file h.R <<'FIXTURE'
### PARSE CONCEPTS ------------------------------------------
# --- Payload ---
# ===========
# -------------------------
# 1. Marketplaces
# -------------------------
x <- 1
# Payload
x <- 1  # note ---
# Short rule --
FIXTURE
  _file h.scss <<'FIXTURE'
// CODE -----------------------------------------------------
a { b: c; }
FIXTURE
  _lint h.R h.scss
  [ "$status" -eq 1 ]
  _expect <<'OUT'
h.R:1: allowed (section header): ### PARSE CONCEPTS ------------------------------------------
h.R:2: allowed (section header): # --- Payload ---
h.R:3: allowed (section header): # ===========
h.R:4: allowed (section header): # -------------------------
h.R:5: allowed (section header): # 1. Marketplaces
h.R:6: allowed (section header): # -------------------------
h.R:8: candidate: # Payload
h.R:9: candidate: # note ---
h.R:10: candidate: # Short rule --
h.scss:1: allowed (section header): // CODE -----------------------------------------------------
OUT
}

@test "shell file header: the block touching the shebang, and no other" {
  _file s.sh <<'FIXTURE'
#!/usr/bin/env bash
# s: does a thing.
#
# Usage: s FILE

# a why
f() { :; }
FIXTURE
  _file nosb.sh <<'FIXTURE'
# shellcheck shell=bash
# not a header
FIXTURE
  _file s.py <<'FIXTURE'
#!/usr/bin/env python3
# python has docstrings
FIXTURE
  _lint s.sh nosb.sh s.py
  [ "$status" -eq 1 ]
  _expect <<'OUT'
s.sh:1: allowed (shebang): #!/usr/bin/env bash
s.sh:2: allowed (file header): # s: does a thing.
s.sh:3: allowed (file header): #
s.sh:4: allowed (file header): # Usage: s FILE
s.sh:6: candidate: # a why
nosb.sh:1: allowed (directive): # shellcheck shell=bash
nosb.sh:2: candidate: # not a header
s.py:1: allowed (shebang): #!/usr/bin/env python3
s.py:2: candidate: # python has docstrings
OUT
}

@test "python directives, PEP 723 block and coding cookie" {
  _file d.py <<'FIXTURE'
#!/usr/bin/env -S uv run --script
# -*- coding: utf-8 -*-
# /// script
# dependencies = [
#   "x",
# ]
# ///
import os  # noqa: F401
import re  # NOQA
a = 1  # type: ignore[assignment]
b = 2  # pyrefly: ignore[bad-return]
# ruff: noqa
# fmt: off
# isort: split
c = 3  # pragma: no cover
# %%
# coding: too late
# pyrefly analyses the whole project
FIXTURE
  _lint d.py
  [ "$status" -eq 1 ]
  [ "$(grep -c 'allowed (directive)' <<<"$output")" -eq 15 ]
  [ "$(grep 'candidate' <<<"$output")" = "$(printf '%s\n' \
    'd.py:17: candidate: # coding: too late' \
    'd.py:18: candidate: # pyrefly analyses the whole project')" ]
}

@test "r: roxygen, chunk options, nolint, air and jarl" {
  _file d.R <<'FIXTURE'
#' Title
#| echo: false
x <- 1 # nolint: object_name_linter.
# fmt: skip
# fmt: skip file
# jarl-ignore any_is_na: reason
x <- 2 # jarl-ignore any_is_na: trailing is not read
# styler: off
FIXTURE
  _lint d.R
  [ "$status" -eq 1 ]
  _expect <<'OUT'
d.R:1: allowed (api doc): #' Title
d.R:2: allowed (directive): #| echo: false
d.R:3: allowed (directive): # nolint: object_name_linter.
d.R:4: allowed (directive): # fmt: skip
d.R:5: allowed (directive): # fmt: skip file
d.R:6: allowed (directive): # jarl-ignore any_is_na: reason
d.R:7: candidate: # jarl-ignore any_is_na: trailing is not read
d.R:8: candidate: # styler: off
OUT
}

@test "r: usethis namespace markers count as directives only as written on their own line" {
  _file d.R <<'FIXTURE'
## usethis namespace: start
#' @importFrom broom tidy
## usethis namespace: end
x <- 1 ## usethis namespace: end
# usethis namespace: start
FIXTURE
  _lint d.R
  [ "$status" -eq 1 ]
  _expect <<'OUT'
d.R:1: allowed (directive): ## usethis namespace: start
d.R:2: allowed (api doc): #' @importFrom broom tidy
d.R:3: allowed (directive): ## usethis namespace: end
d.R:4: candidate: ## usethis namespace: end
d.R:5: candidate: # usethis namespace: start
OUT
}

@test "directives of the other languages" {
  _file d.ts <<'FIXTURE'
/// <reference types="node" />
/* eslint eqeqeq: "off" */
// eslint-disable-next-line no-alert
// @ts-expect-error
// prettier-ignore
// biome-ignore lint: reason
//# sourceMappingURL=a.js.map
// eslint is slow here
FIXTURE
  _file d.scss <<'FIXTURE'
/*-- scss:defaults --*/
/* stylelint-disable */
// prettier-ignore
FIXTURE
  _file d.sql <<'FIXTURE'
-- sqlfluff:dialect:duckdb
SELECT 1; -- noqa: LT01
FIXTURE
  _file d.lua <<'FIXTURE'
-- stylua: ignore
-- luacheck: ignore
---@diagnostic disable
FIXTURE
  _file d.typ <<'FIXTURE'
// @typstyle off
#let a = 1
FIXTURE
  _file d.yaml <<'FIXTURE'
# yaml-language-server: $schema=x.json
a: 1
FIXTURE
  _file d.toml <<'FIXTURE'
#:schema ./s.json
a = 1
FIXTURE
  _lint d.ts d.scss d.sql d.lua d.typ d.yaml d.toml
  [ "$status" -eq 1 ]
  [ "$(grep -c 'allowed (directive)' <<<"$output")" -eq 18 ]
  [ "$(grep 'candidate' <<<"$output")" = 'd.ts:8: candidate: // eslint is slow here' ]
}

@test "lua doc blocks count only when code follows at once" {
  _file d.lua <<'FIXTURE'
--- Detached header.

--- Adds one.
---@param x integer
local function f(x) return x + 1 end
local y = 1 --- trailing
---- four dashes
local z = 2
FIXTURE
  _lint d.lua
  [ "$status" -eq 1 ]
  _expect <<'OUT'
d.lua:1: candidate: --- Detached header.
d.lua:3: allowed (api doc): --- Adds one.
d.lua:4: allowed (directive): ---@param x integer
d.lua:6: candidate: --- trailing
d.lua:7: candidate: ---- four dashes
OUT
}

@test "jsdoc counts only when code follows at once" {
  _file d.js <<'FIXTURE'
/** Detached. */

/** Adds one. */
const f = (x) => x + 1;
/** Same line. */ const g = 1;
const h = 2; /** trailing */
function k() {
  /** before a closing brace */
}
FIXTURE
  _lint d.js
  [ "$status" -eq 1 ]
  _expect <<'OUT'
d.js:1: candidate: /** Detached. */
d.js:3: allowed (api doc): /** Adds one. */
d.js:5: allowed (api doc): /** Same line. */
d.js:6: candidate: /** trailing */
d.js:8: candidate: /** before a closing brace */
OUT
}

@test "rust and typst doc comments" {
  _file d.rs <<'FIXTURE'
//! Crate.
/// Item.
fn f() {}
//// four slashes
FIXTURE
  _file d.typ <<'FIXTURE'
/// Item.
#let a = 1
FIXTURE
  _lint d.rs d.typ
  [ "$status" -eq 1 ]
  _expect <<'OUT'
d.rs:1: allowed (api doc): //! Crate.
d.rs:2: allowed (api doc): /// Item.
d.rs:4: candidate: //// four slashes
d.typ:1: allowed (api doc): /// Item.
OUT
}

# ─── languages, exit status ─────────────────────────────────────────────────

@test "a script without extension takes its language from the shebang" {
  printf '#!/usr/bin/env bash\ntrue # c\n' >tool
  printf '#!/usr/bin/env -S uv run --script\nx = "#"  # c\n' >tool-py
  printf '#!/usr/bin/python3.14\n# c\n' >tool-versioned
  _lint tool tool-py tool-versioned
  [ "$status" -eq 1 ]
  [ "$(grep -c 'candidate: # c' <<<"$output")" -eq 3 ]
}

@test "no candidate exits 0" {
  printf '### A ----\nx <- 1\n' >a.R
  _lint a.R
  [ "$status" -eq 0 ]
}

@test "a named file of unknown language is reported and exits 2" {
  printf 'x\n' >a.xyz
  _lint a.xyz
  [ "$status" -eq 2 ]
  [[ $stderr == *"unreliable: a.xyz: unknown language"* ]]
}

@test "a parse error is reported, the comments still listed" {
  printf 'def f(:\n# c\n' >a.py
  _lint a.py
  [ "$status" -eq 2 ]
  [[ $stderr == *"unreliable: a.py: parse error"* ]]
  [[ $output == *"candidate: # c"* ]]
}

@test "usage errors exit 2" {
  _lint
  [ "$status" -eq 2 ]
  _lint absent.py
  [ "$status" -eq 2 ]
  [[ $stderr == *"no such path"* ]]
}

# ─── default scope ──────────────────────────────────────────────────────────

_tree() {
  local f
  for f in proj/a.py proj/node_modules/m.js proj/rv/r.R proj/.venv/v.py \
    proj/_extensions/mine/e.lua proj/_extensions/owner/theirs/e.lua \
    proj/_extensions/mine/_extensions/owner/dep/e.lua proj/t.bats \
    proj/.luals/types/t.lua proj/demo_files/libs/q/l.js \
    proj/demo_files/chart.py proj/libs/own.py; do
    mkdir -p "$(dirname "$f")"
    case $f in
    *.js) printf '// c\n' >"$f" ;;
    *.lua) printf -- '-- c\n' >"$f" ;;
    *) printf '# c\n' >"$f" ;;
    esac
  done
  touch proj/_extensions/mine/_extension.yml proj/_extensions/owner/theirs/_extension.yml
  printf '# c\na: 1\n' >proj/c.yml
  printf 'text\n' >proj/README.md
}

@test "a walk leaves out vendored trees, configuration and bats, and lists what it skipped" {
  _tree
  _lint proj
  [ "$status" -eq 1 ]
  _expect <<'OUT'
proj/a.py:1: candidate: # c
proj/_extensions/mine/e.lua:1: candidate: -- c
proj/demo_files/chart.py:1: candidate: # c
proj/libs/own.py:1: candidate: # c
OUT
  [[ $stderr == *"skipped (vendored): proj/.luals"* ]]
  [[ $stderr == *"skipped (vendored): proj/demo_files/libs"* ]]
  [[ $stderr == *"skipped (vendored): proj/node_modules"* ]]
  [[ $stderr == *"skipped (vendored): proj/rv"* ]]
  [[ $stderr == *"skipped (vendored): proj/.venv"* ]]
  [[ $stderr == *"skipped (vendored): proj/_extensions/owner"* ]]
  [[ $stderr == *"skipped (vendored): proj/_extensions/mine/_extensions/owner"* ]]
  [[ $stderr == *"not analysed (unknown language): 1 .md"* ]]
}

@test "what is left out is scanned when named" {
  _tree
  _lint proj/node_modules proj/_extensions/owner/theirs proj/c.yml proj/t.bats
  [ "$status" -eq 1 ]
  _expect <<'OUT'
proj/node_modules/m.js:1: candidate: // c
proj/_extensions/owner/theirs/e.lua:1: candidate: -- c
proj/c.yml:1: candidate: # c
proj/t.bats:1: candidate: # c
OUT
}

@test "stubs and rendered libraries are scanned when named, and libs stays out of a named _files folder" {
  _tree
  _lint proj/.luals proj/demo_files/libs
  [ "$status" -eq 1 ]
  _expect <<'OUT'
proj/.luals/types/t.lua:1: candidate: -- c
proj/demo_files/libs/q/l.js:1: candidate: // c
OUT
  cd proj/demo_files
  _lint .
  [ "$output" = 'chart.py:1: candidate: # c' ]
}

@test "in a git repository ignored files are out, untracked ones in, ignored trees scanned when named" {
  git init -q repo
  printf 'skip/\n' >repo/.gitignore
  _file repo/skip/a.py <<<'# ignored'
  _file repo/b.py <<<'# untracked'
  _lint repo
  [ "$status" -eq 1 ]
  [ "$output" = 'repo/b.py:1: candidate: # untracked' ]
  _lint repo/skip
  [ "$output" = 'repo/skip/a.py:1: candidate: # ignored' ]
}

@test "a gitlink folder git cannot list is walked, empty or not" {
  git init -q repo
  mkdir repo/empty repo/full
  git -C repo update-index --add --cacheinfo 160000,0123456789012345678901234567890123456789,empty
  git -C repo update-index --add --cacheinfo 160000,0123456789012345678901234567890123456789,full
  _file repo/full/a.py <<<'# NC'
  run --separate-stderr timeout 30 "$SCRIPT" repo
  [ "$status" -eq 1 ]
  [ "$output" = 'repo/full/a.py:1: candidate: # NC' ]
}

@test "a lua --- comment before a block closer documents nothing" {
  _file a.lua <<'FIXTURE'
while x do
  --- NC
end
if a then
  --- NC
elseif b then
  --- NC
else
  c()
end
repeat
  --- NC
until g
--- RC
function endless() end
--- RC
elsewhere()
FIXTURE
  _lint a.lua
  _expect <<'EXPECTED'
a.lua:2: candidate: --- NC
a.lua:5: candidate: --- NC
a.lua:7: candidate: --- NC
a.lua:12: candidate: --- NC
a.lua:14: allowed (api doc): --- RC
a.lua:16: allowed (api doc): --- RC
EXPECTED
}

@test "qmd: a chunk opening outside every code block is unreliable" {
  _file div.qmd <<'FIXTURE'
<div>
```{r}
# unread
```
</div>
FIXTURE
  _file list.qmd <<'FIXTURE'
Term
:   def

    ```{r}
    # unread
    ```
FIXTURE
  _file shown.qmd <<'FIXTURE'
````markdown
```{r}
```
````
FIXTURE
  _lint div.qmd list.qmd shown.qmd
  [ "$status" -eq 2 ]
  [[ $stderr == *"div.qmd: chunk left unread at line 2"* ]]
  [[ $stderr == *"list.qmd: chunk left unread at line 4"* ]]
  [[ $stderr != *"shown.qmd"* ]]
}

@test "python: prose after type: is no directive" {
  _file a.py <<'FIXTURE'
# type: the kind of study
x = []  # type: list[int]
# type: ignore
# type: (int) -> str
FIXTURE
  _lint a.py
  _expect <<'EXPECTED'
a.py:1: candidate: # type: the kind of study
a.py:2: allowed (directive): # type: list[int]
a.py:3: allowed (directive): # type: ignore
a.py:4: allowed (directive): # type: (int) -> str
EXPECTED
}

@test "qmd: chunk options count only at the top of a chunk" {
  _file a.qmd <<'FIXTURE'
```{r}
#| label: a
#| eval: false
x <- 1
#| NC
```

```{python}

#| NC
```
FIXTURE
  _lint a.qmd
  _expect <<'EXPECTED'
a.qmd:2: allowed (directive): #| label: a
a.qmd:3: allowed (directive): #| eval: false
a.qmd:5: candidate: #| NC
a.qmd:10: candidate: #| NC
EXPECTED
}

@test "dotfiles/agents is vendored, and scanned when named" {
  export XDG_CACHE_HOME="${XDG_CACHE_HOME:-$HOME/.cache}"
  export XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
  export HOME="$BATS_TEST_TMPDIR/home"
  _file "$HOME/dotfiles/agents/skill/a.py" <<<'# vendored'
  _file "$HOME/dotfiles/bin/b.py" <<<'# own'
  cd "$HOME"
  _lint dotfiles
  [ "$output" = 'dotfiles/bin/b.py:1: candidate: # own' ]
  [[ $stderr == *"skipped (vendored): dotfiles/agents"* ]]
  _lint dotfiles/agents
  [ "$output" = 'dotfiles/agents/skill/a.py:1: candidate: # vendored' ]
}

# ─── verify ─────────────────────────────────────────────────────────────────

_pair() {
  printf '%b' "$2" >"before.$1"
  printf '%b' "$3" >"after.$1"
  run "$SCRIPT" --verify "before.$1" "after.$1"
}

@test "verify: removing comments keeps the tree in bash, python, r, yaml and lua" {
  _pair sh '# a\nf() {\n  # b\n  echo "$x" # c\n  # d\n}\n# e\n' 'f() {\n  echo "$x"\n}\n'
  [ "$status" -eq 0 ]
  _pair py 'def f():\n    # a\n    x = 1  # b\n\n    # c\n    return x\n# d\n' 'def f():\n    x = 1\n\n    return x\n'
  [ "$status" -eq 0 ]
  _pair R '# a\nf <- function(x) {\n  # b\n  x + # c\n    1\n}\n' 'f <- function(x) {\n  x +\n    1\n}\n'
  [ "$status" -eq 0 ]
  _pair yaml '# a\nk:\n  # b\n  - 1 # c\n' 'k:\n  - 1\n'
  [ "$status" -eq 0 ]
  _pair lua '-- a\nlocal x = 1 -- b\n' 'local x = 1\n'
  [ "$status" -eq 0 ]
}

@test "verify: a file made of comments only can be emptied" {
  _pair py '# a\n# b\n' ''
  [ "$status" -eq 0 ]
  _pair sh '# a\n' '\n'
  [ "$status" -eq 0 ]
}

@test "verify: a code change is reported" {
  _pair py 'x = 1  # a\n' 'x = 2\n'
  [ "$status" -eq 1 ]
  [[ $output == *"differs: the code changed"* ]]
}

@test "verify: whitespace inside a string or a block scalar is code" {
  _pair sh 'echo "$a $b"\n' 'echo "$a  $b"\n'
  [ "$status" -eq 1 ]
  _pair py 'x = " "\n' 'x = "  "\n'
  [ "$status" -eq 1 ]
  _pair yaml 'a: |\n  x\n  y\n' 'a: |\n  x\n   y\n'
  [ "$status" -eq 1 ]
}

@test "verify: the blank lines a yaml keep scalar holds are code" {
  _pair yaml 'a: |+\n  x\n# k\n\nb: 1\n' 'a: |+\n  x\n\nb: 1\n'
  [ "$status" -eq 1 ]
  _pair yaml 'a: >+\n  x\n\nb: 1\n' 'a: >+\n  x\nb: 1\n'
  [ "$status" -eq 1 ]
  _pair yaml 'a: |+\n  x\n# k\nb: 1\n' 'a: |+\n  x\nb: 1\n'
  [ "$status" -eq 0 ]
  _pair yaml 'a: |\n  x\n# k\n\nb: 1\n' 'a: |\n  x\n\nb: 1\n'
  [ "$status" -eq 0 ]
}

@test "verify: whitespace between typst markup or math nodes is code" {
  _pair typ '$ x $\n' '$x$\n'
  [ "$status" -eq 1 ]
  _pair typ '*a* *b*\n' '*a**b*\n'
  [ "$status" -eq 1 ]
  _pair typ 'see $x$\n' 'see$x$\n'
  [ "$status" -eq 1 ]
  _pair typ 'a #emph[b]\n' 'a#emph[b]\n'
  [ "$status" -eq 1 ]
  _pair typ '// h\na // c\n// d\nb /* e */ *c*\n#f(\n  // g\n  x,\n)\n// i\n' 'a\nb  *c*\n#f(\n  x,\n)\n'
  [ "$status" -eq 0 ]
}

@test "verify: whitespace an f-string prints is code" {
  _pair py "f'{n: d}'\n" "f'{n:d}'\n"
  [ "$status" -eq 1 ]
  _pair py "f'{n:{w} d}'\n" "f'{n:{w}d}'\n"
  [ "$status" -eq 1 ]
  _pair py "f'{a=}'\n" "f'{a = }'\n"
  [ "$status" -eq 1 ]
  _pair py "f'{a + b=}'\n" "f'{a+b=}'\n"
  [ "$status" -eq 1 ]
  _pair py "f'{ a }'  # c\n" "f'{a}'\n"
  [ "$status" -eq 0 ]
}

@test "verify: a blank perl transliteration list is code" {
  _pair pl 'tr/a/ /;\n' 'tr/a//;\n'
  [ "$status" -eq 1 ]
  _pair pl 'y/a/ /;\n' 'y/a//;\n'
  [ "$status" -eq 1 ]
  _pair pl 'tr/a/ /; # c\n' 'tr/a/ /;\n'
  [ "$status" -eq 0 ]
}

@test "verify: a change of line endings is reported" {
  _pair sh 'echo a\nif true; then\n  b\nfi\n' 'echo a\r\nif true; then\r\n  b\r\nfi\r\n'
  [ "$status" -eq 1 ]
  [[ $output == *"differs: the line endings changed"* ]]
  _pair sh 'echo a # c\r\n' 'echo a\r\n'
  [ "$status" -eq 0 ]
}

@test "verify: a python dedent is code" {
  _pair py 'if a:\n    b()\n    c()\n' 'if a:\n    b()\nc()\n'
  [ "$status" -eq 1 ]
}

@test "verify: a command joined into a comment ending in a backslash is reported" {
  _pair sh '# a \\\necho x\n' '# a echo x\n'
  [ "$status" -eq 1 ]
}

@test "verify: a removed directive or api doc is reported" {
  _pair sh '# shellcheck disable=SC2086\necho $a\n' 'echo $a\n'
  [ "$status" -eq 1 ]
  [[ $output == *"removed or edited (1): # shellcheck disable=SC2086"* ]]
  _pair R "#' @export\nf <- 1\n" 'f <- 1\n'
  [ "$status" -eq 1 ]
}

@test "verify: a moved directive or api doc is reported" {
  _pair sh '# shellcheck disable=SC2086\necho $a\necho $b\n' 'echo $a\n# shellcheck disable=SC2086\necho $b\n'
  [ "$status" -eq 1 ]
  [[ $output == *"differs: moved (1): # shellcheck disable=SC2086"* ]]
  _pair py 'x = 1  # noqa\ny = 2\n' 'x = 1\n# noqa\ny = 2\n'
  [ "$status" -eq 1 ]
  _pair R "#' @export\nf <- 1\ng <- 2\n" "f <- 1\n#' @export\ng <- 2\n"
  [ "$status" -eq 1 ]
  _pair qmd '```{r}\n#| eval: false\na()\n```\n\n```{r}\nb()\n```\n' '```{r}\na()\n```\n\n```{r}\n#| eval: false\nb()\n```\n'
  [ "$status" -eq 1 ]
  [[ $output == *"differs: moved (1): #| eval: false"* ]]
}

@test "verify: an added directive is reported" {
  _pair py 'import os\n' '# ruff: noqa\nimport os\n'
  [ "$status" -eq 1 ]
  [[ $output == *"differs: added (1): # ruff: noqa"* ]]
}

@test "verify: a directive activated by removing another comment is reported" {
  _pair qmd '```{r}\n# why\n#| eval: false\na()\n```\n' '```{r}\n#| eval: false\na()\n```\n'
  [ "$status" -eq 1 ]
  [[ $output == *"differs: added (1): #| eval: false"* ]]
  _pair py '# a\n# b\n# -*- coding: latin-1 -*-\nx = 1\n' '# -*- coding: latin-1 -*-\nx = 1\n'
  [ "$status" -eq 1 ]
  [[ $output == *"differs: added (1): # -*- coding: latin-1 -*-"* ]]
  _pair js '/** doc */\n// why\nfunction f() {}\n' '/** doc */\nfunction f() {}\n'
  [ "$status" -eq 1 ]
  [[ $output == *"differs: added (1): /** doc */"* ]]
}

@test "verify: removing the comments around a directive or api doc keeps it in place" {
  _pair sh '# why\n# shellcheck disable=SC2086\necho $a # b\n' '# shellcheck disable=SC2086\necho $a\n'
  [ "$status" -eq 0 ]
  _pair js '// why\n/** doc */\nfunction f() {} // b\n' '/** doc */\nfunction f() {}\n'
  [ "$status" -eq 0 ]
}

@test "COMMENT statements and mermaid attribute labels are code" {
  _file ddl.sql <<'FIXTURE'
COMMENT ON COLUMN t.a IS 'age';
CREATE TABLE t (a int COMMENT 'x');
-- NC
FIXTURE
  _lint ddl.sql
  [ "$output" = 'ddl.sql:3: candidate: -- NC' ]
  _pair sql "COMMENT ON COLUMN t.a IS 'age';\n" "COMMENT ON COLUMN t.b IS 'sex';\n"
  [ "$status" -eq 1 ]
  _pair qmd '```{mermaid}\nerDiagram\n  P {\n    int id "one"\n  }\n```\n' '```{mermaid}\nerDiagram\n  P {\n    int id "two"\n  }\n```\n'
  [ "$status" -eq 1 ]
}

@test "verify: a removed shell file header is reported" {
  _pair sh '#!/bin/sh\n# tool: does a thing.\ntrue\n' '#!/bin/sh\ntrue\n'
  [ "$status" -eq 1 ]
  [[ $output == *"removed or edited (1): # tool: does a thing."* ]]
}

@test "verify: a parse error or an unknown language is unproven" {
  _pair py 'def f(:\n' 'def f(:\n'
  [ "$status" -eq 2 ]
  [[ $output == *"unproven"* ]]
  _pair xyz 'a\n' 'a\n'
  [ "$status" -eq 2 ]
}

@test "verify: a version saved under another extension is unproven" {
  printf 'x = 1\n' >a.py
  printf 'x = 1\n' >a.sh
  run "$SCRIPT" --verify a.py a.sh
  [ "$status" -eq 2 ]
}

@test "verify qmd: chunk and front matter comments can go, prose and code cannot change" {
  local before='---\ntitle: x # a\n---\n\nText.\n\n```{r}\n# b\n```\n\n- i\n\n  ```{python}\n  x = 1  # c\n  # d\n  ```\n'
  _pair qmd "$before" '---\ntitle: x\n---\n\nText.\n\n```{r}\n```\n\n- i\n\n  ```{python}\n  x = 1\n  ```\n'
  [ "$status" -eq 0 ]
  _pair qmd "$before" '---\ntitle: x\n---\n\nOther.\n\n```{r}\n```\n\n- i\n\n  ```{python}\n  x = 1\n  ```\n'
  [ "$status" -eq 1 ]
  [[ $output == *"text around the code chunks"* ]]
  _pair qmd "$before" '---\ntitle: x\n---\n\nText.\n\n```{r}\n```\n\n- i\n\n  ```{python}\n  x = 2\n  ```\n'
  [ "$status" -eq 1 ]
}
