#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.14"
# dependencies = ["tree-sitter-language-pack==1.29.0"]
# ///
"""Inventory the comments of source files, and prove that a cleanup kept the code.

    comment-lint.py PATH...
    comment-lint.py --verify BEFORE AFTER

The inventory prints one line per comment, `path:line: allowed (reason): text` or
`path:line: candidate: text`. The allowed forms are closed: shebang, tool-read
directive, API documentation, section header, shell file header. A directory is
walked without its vendored trees, configuration files and `.bats` suites; each
of those is scanned when named. Exit status is 0 with no candidate, 1 with
candidates, 2 when a file could not be analysed reliably.

Shell code the bash grammar cannot parse is read by `shfmt` when it is on the
PATH and accepts it, and SCSS the scss grammar cannot parse by `postcss-scss`,
run by Node from the css-gate toolchain.

`--verify` compares two versions of a file by their syntax trees without comments,
and requires every shebang, directive, API documentation and shell file header
comment to stay in place, none being removed, moved or added. Code read by
`shfmt` or `postcss-scss` must also keep its source outside comments, trailing
blanks and empty lines apart. Exit status is 0 when identical, 1 when they differ, 2 when unproven.
"""

import argparse
import json
import re
import subprocess
import sys
from bisect import bisect_left
from collections import Counter
from collections.abc import Iterator
from dataclasses import dataclass
from pathlib import Path
from typing import Any

from tree_sitter_language_pack import get_parser

EXTENSIONS = {
    ".sh": "bash",
    ".bash": "bash",
    ".bats": "bash",
    ".py": "python",
    ".pyi": "python",
    ".r": "r",
    ".rs": "rust",
    ".lua": "lua",
    ".sql": "sql",
    ".js": "javascript",
    ".mjs": "javascript",
    ".cjs": "javascript",
    ".jsx": "javascript",
    ".ts": "typescript",
    ".tsx": "tsx",
    ".css": "css",
    ".scss": "scss",
    ".typ": "typst",
    ".pl": "perl",
    ".pm": "perl",
    ".yaml": "yaml",
    ".yml": "yaml",
    ".toml": "toml",
    ".json": "json5",
    ".jsonc": "json5",
    ".json5": "json5",
    ".qmd": "qmd",
    ".rmd": "qmd",
}
NAMES = {
    ".bashrc": "bash",
    ".bash_profile": "bash",
    ".bash_aliases": "bash",
    ".bash_logout": "bash",
    ".profile": "bash",
    ".blerc": "bash",
    ".Rprofile": "r",
    "Rprofile.site": "r",
}
INTERPRETERS = {
    "bash": "bash",
    "sh": "bash",
    "dash": "bash",
    "python": "python",
    "uv": "python",
    "Rscript": "r",
    "perl": "perl",
    "lua": "lua",
    "node": "javascript",
}
CHUNK_LANGUAGES = {
    "r": "r",
    "python": "python",
    "bash": "bash",
    "sh": "bash",
    "sql": "sql",
    "lua": "lua",
    "julia": "julia",
    "rust": "rust",
    "perl": "perl",
    "js": "javascript",
    "javascript": "javascript",
    "ojs": "javascript",
    "css": "css",
    "scss": "scss",
    "typst": "typst",
    "dot": "dot",
    "mermaid": "mermaid",
    "html": "html",
    "openxml": "html",
    "tex": "latex",
    "latex": "latex",
    "yaml": "yaml",
    "toml": "toml",
}
CHUNK_OPTIONS = {
    "r": "#|",
    "python": "#|",
    "julia": "#|",
    "bash": "#|",
    "perl": "#|",
    "sql": "--|",
    "lua": "--|",
    "javascript": "//|",
    "rust": "//|",
    "scss": "//|",
    "dot": "//|",
    "mermaid": "%%|",
}
SCRIPT_CHUNK_OPTIONS = ("r", "python")
CONFIG_LANGUAGES = frozenset({"yaml", "toml", "json5"})
CODE_NODES = frozenset({"comment_statement", "keyword_comment", "er_attribute_comment"})
VENDORED = frozenset({"node_modules", "rv", ".venv", ".luals"})
PRUNED = frozenset({".git", "__pycache__"})
STRING_LIKE = (
    "string",
    "heredoc",
    "scalar",
    "template",
    "regex",
    "raw",
    "char",
    "quoted",
    "content",
    "word",
    "text",
    "format_specifier",
    "transliteration",
)

JS_DIRECTIVE = (
    r"/\*\s*eslint\s|(//|/\*)\s*(eslint-(disable|enable)|@ts-(ignore|expect-error|nocheck|check)\b"
    r"|prettier-ignore|biome-ignore)|///\s*<reference\s|(//|/\*)[#@]\s*sourceMappingURL="
)
CSS_DIRECTIVE = (
    r"/\*--\s*scss:(uses|functions|rules|defaults|mixins)\s*--\*/"
    r"|(//|/\*)\s*(stylelint-(disable|enable)|prettier-ignore)|/\*#\s*sourceMappingURL="
)
DIRECTIVES = {
    "bash": r"#\s*shellcheck\s+(disable|enable|source|source-path|shell|external-sources)=",
    "python": (
        r"#\s*((?i:noqa)\b|ruff\s*:|flake8\s*:\s*noqa|type\s*:\s*(ignore\b|\()|pyrefly\s*:"
        r"|fmt\s*:\s*(off|on|skip)\b|isort\s*:|pragma\s*:|%%)"
    ),
    "r": r"#\s*(nolint\b|fmt\s*:\s*(skip|table)\b|%%)",
    "lua": r"---@|--\s*(stylua\s*:\s*ignore|luacheck\s*:)",
    "javascript": JS_DIRECTIVE,
    "typescript": JS_DIRECTIVE,
    "tsx": JS_DIRECTIVE,
    "css": CSS_DIRECTIVE,
    "scss": CSS_DIRECTIVE,
    "sql": r"(--|/\*)\s*((?i:noqa)\b|sqlfluff\s*:)",
    "typst": r"(//|/\*)\s*@typstyle\s+off\b",
    "yaml": r"#\s*yaml-language-server(-disable|\s*:)",
    "toml": r"#:schema\s",
}
OWN_LINE_DIRECTIVES = {
    "r": r"#\s*jarl-ignore(-start|-end|-file)?\b|## usethis namespace: (start|end)$"
}
CODING = re.compile(r"[ \t\f]*#.*?coding[:=][ \t]*[-_.a-zA-Z0-9]+")
ANYWHERE_DOCS = {
    "rust": r"///(?!/)|//!|/\*\*(?![*/])|/\*!",
    "typst": r"///(?!/)",
}
ATTACHED_DOCS = {
    "lua": "---",
    "javascript": "/**",
    "typescript": "/**",
    "tsx": "/**",
}
RULE = r"[-=─]{3,}"
CHUNK_OPENING = re.compile(rb"^[ \t>]*(`{3,}|~{3,})[ \t]*\{=?[A-Za-z]", re.MULTILINE)
CSS_GATE = Path.home() / ".local/share/css-gate/node_modules"
SCSS_READER = r"""
const scss = require(require("path").join(process.argv[1], "postcss-scss"));
const css = require("fs").readFileSync(0, "utf8");
const spans = [];
let hidden = false;
const at = (offset) => Buffer.byteLength(css.slice(0, offset));
const keys = ["type", "prop", "value", "important", "selector", "name", "params"];
const visible = (text) =>
  text.replace(
    /"(?:[^"\\#]|\\[\s\S]|#(?!\{))*"|'(?:[^'\\#]|\\[\s\S]|#(?!\{))*'|(?<![-\w}\\]|[^\x00-\x7f])url\(\s*(?:[!#%&*-~]|[^\x00-\x7f]|\\[\s\S])*\s*\)/gi,
    (match) => (match.includes("#{") ? match : ""),
  );
const code = (node) => {
  if (node.type === "comment") {
    spans.push([at(node.source.start.offset), at(node.source.end.offset)]);
    return null;
  }
  for (const raw of Object.values(node.raws)) {
    const text = typeof raw === "string" ? raw : raw && raw.raw;
    if (typeof text === "string" && /\/[*/]/.test(text)) hidden = true;
  }
  const kept = {};
  for (const key of keys) if (node[key] !== undefined) kept[key] = node[key];
  for (const key of ["prop", "value", "selector", "name", "params"]) {
    if (typeof node[key] === "string" && /\/[*/]/.test(visible(node[key]))) hidden = true;
  }
  if (node.nodes) kept.nodes = node.nodes.map(code).filter((child) => child !== null);
  return kept;
};
const tree = code(scss.parse(css));
process.stdout.write(JSON.stringify({ tree, spans, hidden }));
"""


@dataclass
class Unit:
    """One stretch of a file written in a single language."""

    lang: str
    data: bytes
    row: int = 0
    chunk: bool = False
    span: tuple[int, int] = (0, 0)


@dataclass
class ForeignTree:
    """A unit read by shfmt or postcss-scss: its code without positions, and its comment spans."""

    code: Any
    spans: list[tuple[int, int]]


@dataclass
class Comment:
    """A comment node, positioned within its unit."""

    start: int
    row: int
    end_row: int
    text: str
    own: bool
    tail: str
    reason: str | None = None


def from_shebang(data: bytes) -> str | None:
    first = data.split(b"\n", 1)[0].decode(errors="replace")
    if not first.startswith("#!"):
        return None
    words = first[2:].split()
    if words and Path(words[0]).name == "env":
        words = [w for w in words[1:] if not w.startswith("-") and "=" not in w]
    if not words:
        return None
    command = Path(words[0]).name
    return INTERPRETERS.get(command) or INTERPRETERS.get(command.rstrip("0123456789."))


def detect(path: Path, data: bytes) -> str | None:
    return NAMES.get(path.name) or EXTENSIONS.get(path.suffix.lower()) or from_shebang(data)


def parse(lang: str, data: bytes) -> Any:
    return get_parser(lang).parse(data).root_node


def is_comment(node: Any, lang: str) -> bool:
    kind = node.type
    if kind in CODE_NODES or (lang == "css" and kind == "js_comment"):
        return False
    return "comment" in kind or kind in ("marginalia", "pod")


def nodes(root: Any) -> Iterator[Any]:
    stack = [root]
    while stack:
        node = stack.pop()
        yield node
        stack.extend(reversed(node.children))


def comment_nodes(root: Any, lang: str) -> Iterator[Any]:
    stack = [root]
    while stack:
        node = stack.pop()
        if is_comment(node, lang):
            yield node
        else:
            stack.extend(reversed(node.children))


def strip_shell(node: Any, comments: list[tuple[int, int, str]]) -> Any:
    if isinstance(node, list):
        items = (strip_shell(item, comments) for item in node)
        return [item for item in items if item is not None]
    if not isinstance(node, dict):
        return node
    if "Hash" in node:
        comments.append((node["Hash"]["Offset"], node["End"]["Offset"], node.get("Text", "")))
        return None
    if isinstance(node.get("Offset"), int):
        return None
    kept = {key: strip_shell(value, comments) for key, value in node.items()}
    return {key: value for key, value in kept.items() if value is not None and value != []}


def misread_comment(data: bytes, start: int, end: int, text: str) -> bool:
    if data[start + 1 : end] != text.encode():
        return True
    if data[start:].split(b"\n", 1)[0].endswith(b"\\"):
        return True
    while data.endswith(b"\\\n", 0, start):
        start -= 2
    return start > 0 and data[start - 1] not in b" \t\n;&|("


def shell_tree(data: bytes) -> ForeignTree | None:
    if b"\r" in data or b"\0" in data:
        return None
    for dialect in ("bash", "bats"):
        try:
            res = subprocess.run(
                ["shfmt", "-ln", dialect, "--to-json"], input=data, capture_output=True
            )
        except FileNotFoundError:
            return None
        if res.returncode == 0:
            break
    else:
        return None
    comments: list[tuple[int, int, str]] = []
    tree = strip_shell(json.loads(res.stdout), comments)
    if any(misread_comment(data, *comment) for comment in comments):
        return None
    return ForeignTree(tree.get("Stmts"), sorted((start, end) for start, end, _ in comments))


def scss_tree(data: bytes) -> ForeignTree | None:
    if data.startswith((b"\xef\xbb\xbf", b"\xef\xbf\xbe")):
        return None
    try:
        data.decode()
        res = subprocess.run(
            ["node", "-e", SCSS_READER, str(CSS_GATE)], input=data, capture_output=True
        )
    except (UnicodeDecodeError, FileNotFoundError):
        return None
    if res.returncode != 0:
        return None
    read = json.loads(res.stdout)
    spans = sorted((start, end) for start, end in read["spans"])
    for start, end in spans:
        text = data[start:end]
        if not text.startswith((b"//", b"/*")) or (
            text.startswith(b"/*") and (not text.endswith(b"*/") or b"#{" in text)
        ):
            return None
    if read["hidden"]:
        return None
    return ForeignTree(read["tree"], spans)


SECOND_READERS = {"bash": ("shfmt", shell_tree), "scss": ("postcss-scss", scss_tree)}


def comment_spans(unit: Unit, root: Any) -> Iterator[tuple[int, int, int]]:
    if isinstance(root, ForeignTree):
        for start, end in root.spans:
            yield start, end, unit.data.count(b"\n", 0, start)
    else:
        for node in comment_nodes(root, unit.lang):
            yield node.start_byte, node.end_byte, node.start_point.row


def collect(unit: Unit, root: Any) -> list[Comment]:
    found = []
    for start, stop, row in comment_spans(unit, root):
        raw = unit.data[start:stop].rstrip()
        end = start + len(raw)
        line_start = unit.data.rfind(b"\n", 0, start) + 1
        line_end = unit.data.find(b"\n", end)
        tail = unit.data[end : line_end if line_end >= 0 else len(unit.data)]
        found.append(
            Comment(
                start=start,
                row=row,
                end_row=row + raw.count(b"\n"),
                text=raw.decode(errors="replace"),
                own=not unit.data[line_start:start].strip(),
                tail=tail.strip().decode(errors="replace"),
            )
        )
    return found


def body(text: str) -> str:
    if text.startswith("/*"):
        return text[2:].removesuffix("*/").strip()
    if text.startswith("--"):
        return text[2:].strip()
    return text.lstrip(text[:1]).strip()


def is_ruler(comment: Comment | None) -> bool:
    if comment is None or comment.row != comment.end_row:
        return False
    text = comment.text
    return bool(re.fullmatch(r"#{4,}", text) or re.fullmatch(RULE, body(text)))


def is_header(comment: Comment, own: dict[int, Comment]) -> bool:
    if not comment.own or comment.row != comment.end_row:
        return False
    if is_ruler(comment):
        return True
    title = body(comment.text)
    if not re.search(r"\w", title):
        return False
    if re.search(rf"\s{RULE}$", title):
        return True
    return is_ruler(own.get(comment.row - 1)) and is_ruler(own.get(comment.row + 1))


def script_block_rows(own: dict[int, Comment]) -> set[int]:
    rows: set[int] = set()
    for row, comment in own.items():
        if not re.fullmatch(r"# /// [a-zA-Z0-9-]+", comment.text):
            continue
        end, cursor = None, row + 1
        while cursor in own and own[cursor].text.startswith("#"):
            if own[cursor].text == "# ///":
                end = cursor
            cursor += 1
        if end is not None:
            rows.update(range(row, end + 1))
    return rows


def file_header_rows(unit: Unit, own: dict[int, Comment]) -> set[int]:
    if unit.lang != "bash" or unit.chunk or not unit.data.startswith(b"#!"):
        return set()
    rows: set[int] = set()
    row = 1
    while row in own:
        rows.add(row)
        row += 1
    return rows


def documents_code(
    comment: Comment, marker: str, own: dict[int, Comment], lines: list[bytes]
) -> bool:
    if comment.tail:
        return not comment.tail.startswith(("//", "/*", "--", "}", ")", "]"))
    row = comment.end_row + 1
    while row in own and own[row].text.startswith(marker):
        row = own[row].end_row + 1
    if row in own or row >= len(lines):
        return False
    first = lines[row].strip()
    if marker == ATTACHED_DOCS["lua"] and re.match(rb"(end|else|elseif|until)\b", first):
        return False
    return bool(first) and not first.startswith((b"}", b")", b"]"))


def is_directive(unit: Unit, comment: Comment) -> bool:
    lang, text = unit.lang, comment.text
    if (pattern := DIRECTIVES.get(lang)) and re.match(pattern, text):
        return True
    if comment.own and (pattern := OWN_LINE_DIRECTIVES.get(lang)) and re.match(pattern, text):
        return True
    if lang == "python" and unit.row + comment.row < 2 and comment.own and CODING.match(text):
        return True
    if lang == "python" and not comment.own and re.match(r"#\s*type\s*:", text):
        return True
    prefix = CHUNK_OPTIONS.get(lang)
    if not prefix or not comment.own or not text.startswith(prefix):
        return False
    if unit.chunk:
        above = unit.data.split(b"\n")[: comment.row]
        return all(line.startswith(prefix.encode()) for line in above)
    return lang in SCRIPT_CHUNK_OPTIONS


def is_api_doc(unit: Unit, comment: Comment, own: dict[int, Comment], lines: list[bytes]) -> bool:
    lang, text = unit.lang, comment.text
    if lang == "r":
        return comment.own and text.startswith("#'")
    if (pattern := ANYWHERE_DOCS.get(lang)) and re.match(pattern, text):
        return True
    marker = ATTACHED_DOCS.get(lang)
    if not marker or not comment.own or not text.startswith(marker):
        return False
    if text.startswith(marker + marker[-1]) or text.startswith("/**/"):
        return False
    return documents_code(comment, marker, own, lines)


def classify(unit: Unit, comments: list[Comment]) -> None:
    lines = unit.data.split(b"\n")
    own = {c.row: c for c in comments if c.own}
    script_block = script_block_rows(own) if unit.lang == "python" else set()
    file_header = file_header_rows(unit, own)
    for comment in comments:
        if (
            comment.row == 0
            and unit.row == 0
            and not unit.chunk
            and comment.text.startswith("#!")
            and unit.data.startswith(b"#!")
        ):
            comment.reason = "shebang"
        elif comment.row in script_block or is_directive(unit, comment):
            comment.reason = "directive"
        elif is_api_doc(unit, comment, own, lines):
            comment.reason = "api doc"
        elif is_header(comment, own):
            comment.reason = "section header"
        elif comment.row in file_header and comment.own:
            comment.reason = "file header"


def fence_source(data: bytes, content: Any, indent: int) -> bytes:
    kept = bytearray()
    cursor = content.start_byte
    for child in content.children:
        if child.type == "block_continuation":
            kept += data[cursor : child.start_byte]
            cursor = max(cursor, child.end_byte)
    kept += data[cursor : content.end_byte]
    pad = re.compile(rb"^ {0,%d}" % indent)
    return b"".join(pad.sub(b"", line) for line in bytes(kept).splitlines(keepends=True))


def fence_unit(data: bytes, block: Any) -> tuple[Unit | None, str | None]:
    parts = {child.type: child for child in block.children}
    info = parts.get("info_string")
    if info is None:
        return None, None
    declared = re.match(
        r"\{=?([A-Za-z][\w.+-]*)(?=[\s,}])", data[info.start_byte : info.end_byte].decode()
    )
    if not declared:
        return None, None
    lang = CHUNK_LANGUAGES.get(declared[1].lower())
    if lang is None:
        line = block.start_point.row + 1
        return None, f"unknown chunk language `{declared[1]}` at line {line}"
    delimiters = [c for c in block.children if c.type == "fenced_code_block_delimiter"]
    opening = data[delimiters[0].start_byte : delimiters[0].end_byte]
    start = data.find(b"\n", info.end_byte) + 1 or block.end_byte
    end = block.end_byte
    if len(delimiters) > 1:
        end = data.rfind(b"\n", 0, delimiters[-1].start_byte) + 1
    span = (start, max(start, end))
    content = parts.get("code_fence_content")
    if content is None:
        return Unit(lang, b"", data.count(b"\n", 0, start), True, span), None
    source = fence_source(data, content, len(opening) - len(opening.lstrip()))
    return Unit(lang, source, content.start_point.row, True, span), None


def split(lang: str, data: bytes) -> tuple[list[Unit], list[str]]:
    if lang != "qmd":
        return [Unit(lang, data, span=(0, len(data)))], []
    units: list[Unit] = []
    problems: list[str] = []
    blocks: list[tuple[int, int]] = []
    for node in nodes(parse("markdown", data)):
        if node.type == "minus_metadata":
            span = (node.start_byte, node.end_byte)
            units.append(Unit("yaml", data[slice(*span)], node.start_point.row, True, span))
        elif node.type == "fenced_code_block":
            blocks.append((node.start_byte, node.end_byte))
            unit, problem = fence_unit(data, node)
            if unit:
                units.append(unit)
            if problem:
                problems.append(problem)
    for opening in CHUNK_OPENING.finditer(data):
        at = opening.start(1)
        if not any(start <= at < end for start, end in blocks):
            line = data.count(b"\n", 0, at) + 1
            problems.append(f"chunk left unread at line {line}")
    return units, problems


def parse_unit(unit: Unit, foreign: bool) -> tuple[Any, str | None]:
    root = parse(unit.lang, unit.data)
    second = SECOND_READERS.get(unit.lang)
    if not root.has_error and not (foreign and second):
        return root, None
    if second and (tree := second[1](unit.data)):
        return tree, None
    if second and not root.has_error:
        return root, f"{second[0]} cannot read the unit at line {unit.row + 1}"
    bad = next((n for n in nodes(root) if n.is_error or n.is_missing), root)
    return root, f"parse error at line {unit.row + bad.start_point.row + 1}"


def analyse(
    lang: str, data: bytes, foreign: bool = False
) -> tuple[list[tuple[Unit, Any, list[Comment]]], list[str]]:
    units, problems = split(lang, data)
    analysed = []
    for unit in units:
        root, problem = parse_unit(unit, foreign)
        if problem:
            problems.append(problem)
        comments = collect(unit, root)
        classify(unit, comments)
        analysed.append((unit, root, comments))
    return analysed, problems


def git_files(root: Path) -> list[str]:
    res = subprocess.run(
        ["git", "-C", str(root), "ls-files", "-z", "--cached", "--others", "--exclude-standard"],
        capture_output=True,
    )
    if res.returncode:
        return []
    names = res.stdout.decode(errors="surrogateescape").split("\0")
    return [name for name in names if name not in ("", "./")]


def listed(root: Path) -> Iterator[Path]:
    names = git_files(root)
    if names:
        for name in sorted(set(names)):
            path = root / name
            if path.is_symlink():
                continue
            if path.is_dir():
                yield from listed(path)
            elif path.is_file():
                yield path
        return
    for folder, dirs, files in root.walk():
        dirs[:] = sorted(d for d in dirs if d not in PRUNED)
        for name in sorted(files):
            path = folder / name
            if not path.is_symlink() and path.is_file():
                yield path


def vendored_tree(root: Path, path: Path) -> Path | None:
    parts = path.relative_to(root).parts[:-1]
    for i, part in enumerate(parts):
        here = root.joinpath(*parts[: i + 1])
        if part in VENDORED or (part == "libs" and here.resolve().parent.name.endswith("_files")):
            return here
        if part == "_extensions" and i + 1 < len(parts):
            extension = here / parts[i + 1]
            nested = "_extensions" in here.parent.resolve().parts
            if nested or not (extension / "_extension.yml").is_file():
                return extension
    agents = (Path.home() / "dotfiles" / "agents").resolve()
    if path.resolve().is_relative_to(agents) and not root.resolve().is_relative_to(agents):
        return root / agents.relative_to(root.resolve())
    return None


@dataclass
class Report:
    """Running totals of an inventory."""

    comments: int = 0
    candidates: int = 0
    files: int = 0
    unreliable: int = 0

    def fail(self, path: Path, why: str) -> None:
        self.unreliable += 1
        print(f"unreliable: {path}: {why}", file=sys.stderr)

    def scan(self, path: Path, lang: str, data: bytes) -> None:
        try:
            analysed, problems = analyse(lang, data)
        except Exception as exc:
            self.fail(path, f"{type(exc).__name__}: {exc}")
            return
        self.files += 1
        for problem in problems:
            self.fail(path, problem)
        found = sorted(
            ((unit.row + c.row, unit.row + c.end_row, c) for unit, _, cs in analysed for c in cs),
            key=lambda item: item[0],
        )
        for start, end, comment in found:
            self.comments += 1
            where = f"{start + 1}" if start == end else f"{start + 1}-{end + 1}"
            if comment.reason:
                verdict = f"allowed ({comment.reason})"
            else:
                verdict = "candidate"
                self.candidates += 1
            print(f"{path}:{where}: {verdict}: {comment.text.splitlines()[0]}")


def inventory(targets: list[Path]) -> int:
    report = Report()
    unknown: Counter[str] = Counter()
    skipped: set[Path] = set()
    for target in targets:
        named = not target.is_dir()
        for path in [target] if named else listed(target):
            if not named and (tree := vendored_tree(target, path)):
                skipped.add(tree)
                continue
            try:
                with path.open("rb") as handle:
                    head = handle.readline(256)
                    lang = detect(path, head)
                    if lang is None:
                        if named or head.startswith(b"#!"):
                            report.fail(path, "unknown language")
                        else:
                            unknown[path.suffix or path.name] += 1
                        continue
                    if not named and (lang in CONFIG_LANGUAGES or path.suffix == ".bats"):
                        continue
                    data = head + handle.read()
            except OSError as exc:
                report.fail(path, exc.strerror or str(exc))
                continue
            report.scan(path, lang, data)
    for tree in sorted(skipped):
        print(f"skipped (vendored): {tree}", file=sys.stderr)
    if unknown:
        counts = ", ".join(f"{n} {suffix}" for suffix, n in sorted(unknown.items()))
        print(f"not analysed (unknown language): {counts}", file=sys.stderr)
    print(
        f"{report.comments} comments, {report.candidates} candidates, "
        f"{report.files} files analysed, {report.unreliable} problems",
        file=sys.stderr,
    )
    if report.unreliable:
        return 2
    return 1 if report.candidates else 0


def kept_lines(node: Any, unit: Unit) -> bytes:
    if unit.lang != "yaml" or node.type != "block_scalar":
        return b""
    text = unit.data[node.start_byte : node.end_byte]
    if b"+" not in text.split(b"\n", 1)[0].split(b"#", 1)[0]:
        return b""
    rest = unit.data[node.start_byte + len(text.rstrip()) :]
    blank = rest[: len(rest) - len(rest.lstrip())]
    return blank[: blank.rfind(b"\n") + 1]


def signature(node: Any, unit: Unit) -> tuple[Any, ...] | None:
    if is_comment(node, unit.lang):
        return None
    echoed = node.type == "interpolation" and any(c.type == "=" for c in node.children)
    if echoed or not node.children:
        return (node.type, unit.data[node.start_byte : node.end_byte])
    string_like = any(word in node.type for word in STRING_LIKE)
    items: list[Any] = []
    gap = b""
    cursor = node.start_byte

    def flush(spaced: bool) -> None:
        kept = gap if string_like else gap.strip()
        if spaced and gap and not kept:
            kept = b" "
        if kept:
            items.append(kept)

    for child in node.children:
        gap += unit.data[cursor : child.start_byte]
        cursor = child.end_byte
        part = signature(child, unit)
        if part is None:
            continue
        beside_break = "parbreak" in (child.type, items[-1][0] if items else None)
        flush(spaced=unit.lang == "typst" and bool(items) and not beside_break)
        items.append(part)
        gap = b""
    gap += unit.data[cursor : node.end_byte]
    flush(spaced=False)
    if kept := kept_lines(node, unit):
        items.append(kept)
    return (node.type, tuple(items)) if items else None


def bare_lines(data: bytes, spans: list[tuple[int, int]]) -> list[bytes]:
    cursors = [0, *(end for _, end in spans)]
    stops = [*(start for start, _ in spans), len(data)]
    bare = b"".join(data[a:b] for a, b in zip(cursors, stops, strict=True))
    return [line for line in (raw.rstrip(b" \t") for raw in bare.split(b"\n")) if line]


def tree_of(root: Any, unit: Unit) -> Any:
    if not unit.data.strip():
        return None
    if isinstance(root, ForeignTree):
        return root.code, bare_lines(unit.data, root.spans)
    return signature(root, unit)


def skeleton(data: bytes, units: list[Unit]) -> bytes:
    out = bytearray()
    cursor = 0
    for unit in sorted(units, key=lambda u: u.span):
        out += data[cursor : unit.span[0]] + b"\0" + unit.lang.encode() + b"\0"
        cursor = unit.span[1]
    return bytes(out + data[cursor:])


def code_starts(unit: Unit, root: Any) -> list[int]:
    if isinstance(root, ForeignTree):
        hidden = {at for start, end in root.spans for at in range(start, end)}
        return [
            at for at, byte in enumerate(unit.data) if byte not in b" \t\n" and at not in hidden
        ]
    starts: list[int] = []
    stack = [root]
    while stack:
        node = stack.pop()
        if is_comment(node, unit.lang):
            continue
        if node.children:
            stack.extend(reversed(node.children))
        elif unit.data[node.start_byte : node.end_byte].strip():
            starts.append(node.start_byte)
    return starts


def placed(
    analysed: list[tuple[Unit, Any, list[Comment]]], exact: bool
) -> list[tuple[tuple[Any, ...], str | None]]:
    found: list[tuple[tuple[Any, ...], str | None]] = []
    for index, (unit, root, comments) in enumerate(analysed):
        starts = code_starts(unit, root) if exact else []
        for c in comments:
            where = (index, bisect_left(starts, c.start), c.own) if exact else ()
            found.append(((*where, c.text), c.reason))
    return found


def protected_changes(
    old: list[tuple[Unit, Any, list[Comment]]],
    new: list[tuple[Unit, Any, list[Comment]]],
    exact: bool,
) -> list[str]:
    reasons = ("shebang", "directive", "api doc", "file header")
    before, after = placed(old, exact), placed(new, exact)
    kept = Counter(key for key, reason in after if reason in reasons)
    lost = Counter(key for key, reason in before if reason in reasons) - kept
    gained = kept - Counter(key for key, reason in before if reason in reasons)
    lost_texts = {key[-1] for key in lost}
    gained_texts = {key[-1] for key in gained}
    changes = []
    for key, count in lost.items():
        verb = "moved" if key[-1] in gained_texts else "removed or edited"
        changes.append(f"{verb} ({count}): {key[-1].splitlines()[0]}")
    for key, count in gained.items():
        if key[-1] not in lost_texts:
            changes.append(f"added ({count}): {key[-1].splitlines()[0]}")
    return changes


def verify(before: Path, after: Path) -> int:
    try:
        old, new = before.read_bytes(), after.read_bytes()
        old_lang, new_lang = detect(before, old), detect(after, new)
        lang = new_lang or old_lang
        if lang is None or (old_lang and old_lang != lang):
            print(f"unproven: unknown or mismatched language ({old_lang}, {new_lang})")
            return 2
        old_units, old_problems = analyse(lang, old)
        new_units, new_problems = analyse(lang, new)
        if any(isinstance(root, ForeignTree) for _, root, _ in old_units + new_units):
            old_units, old_problems = analyse(lang, old, foreign=True)
            new_units, new_problems = analyse(lang, new, foreign=True)
        for path, problems in ((before, old_problems), (after, new_problems)):
            for problem in problems:
                print(f"unproven: {path}: {problem}")
        if old_problems or new_problems:
            return 2
        differences = []
        if lang == "qmd" and skeleton(old, [u for u, _, _ in old_units]) != skeleton(
            new, [u for u, _, _ in new_units]
        ):
            differences.append("the text around the code chunks changed")
        elif len(old_units) != len(new_units):
            differences.append("the number of code chunks changed")
        else:
            for (a, a_root, _), (b, b_root, _) in zip(old_units, new_units, strict=True):
                if a.lang != b.lang or tree_of(a_root, a) != tree_of(b_root, b):
                    differences.append(f"the code changed in the unit at line {b.row + 1}")
        if (b"\r\n" in old) != (b"\r\n" in new):
            differences.append("the line endings changed")
        differences += protected_changes(old_units, new_units, exact=not differences)
    except Exception as exc:
        print(f"unproven: {type(exc).__name__}: {exc}")
        return 2
    for difference in differences:
        print(f"differs: {difference}")
    if differences:
        return 1
    print(f"identical without comments: {before} {after}")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n", 1)[0] if __doc__ else None)
    parser.add_argument("paths", nargs="*", type=Path, help="files or directories to inventory")
    parser.add_argument("--verify", nargs=2, type=Path, metavar=("BEFORE", "AFTER"))
    args = parser.parse_args()
    if bool(args.verify) == bool(args.paths):
        parser.error("give either paths or --verify BEFORE AFTER")
    sys.setrecursionlimit(20_000)
    if args.verify:
        return verify(*args.verify)
    missing = [str(p) for p in args.paths if not p.exists()]
    if missing:
        parser.error(f"no such path: {', '.join(missing)}")
    return inventory(args.paths)


if __name__ == "__main__":
    sys.exit(main())
