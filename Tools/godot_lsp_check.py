#!/usr/bin/env python3
"""Typecheck the files just edited against the running Godot editor's LSP, in ~0.25 s.

    python Tools/godot_lsp_check.py                       # the .gd files the working tree changed
    python Tools/godot_lsp_check.py Core/Card.gd          # named files
    python Tools/godot_lsp_check.py --json                # machine-readable
    python Tools/godot_lsp_check.py --port 6005 --timeout 15

Why this exists next to `Tools/check_scripts.gd`: that gate starts a whole headless engine to
typecheck the tree, which is the right cost once per commit and the wrong cost once per edit - it
is the slowest step of the inner loop at roughly five seconds for the tree, and about half a second
even when scoped to one file. Godot's editor already runs a language server on `127.0.0.1:6005`,
and an LSP answers `textDocument/publishDiagnostics` for one file from its index, in milliseconds.
So this is the same verdict the compile gate reaches, asked the way an editor asks it.

The policy is this repository's, not the LSP's: `project.godot` raises the engine's warnings to
errors, so `severity` 2 is a failing verdict here exactly as it is in `check_scripts.gd`. A
diagnostic the LSP calls information or a hint changes no verdict.

The dangerous failure is a false PASS, so every way of not being able to judge is exit 2 - no
server on the port, a file that does not exist, a server that never answers. "Nothing is wrong"
and "I could not look" must never print the same thing, the rule `Tools/preflight.ps1` states for
a skipped migration gate.

A running editor indexes the disk lazily. A `class_name` script written by an agent is in no
server's class cache until the editor rescans, so a file that uses the type reads as broken to a
server that has simply not looked yet. The same lag answers about a *member*: a constant, function
or variable added to a class the editor parsed before the edit reads as missing
(`Cannot find member "X" in base "Y"`, `Static function "X()" not found in base "Y"`) or, through
an instance, as `The property "X" is not present on the inferred type "Y"`. Both answers are exit 2
with a note naming the declaring file - never a red verdict - and only while *every* failing
diagnostic is one of them and the name is declared in that file on disk with a kind the shape can
be about (a class name reaches const/enum/static members, a call needs a function, an instance
reaches every declaration). A batch with one genuine error beside a stale one is still a failing
run, and a name nothing declares is a mistake.

What it cannot see: the editor holds its own unsaved buffers, and an agent edits files on disk. A
file open in the editor with unsaved changes is judged on its saved text here, so a clean answer
describes the disk rather than the screen.

Exit codes: 0 no failing diagnostic, 1 a warning or error, 2 the question could not be answered.
"""

from __future__ import annotations

import argparse
import json
import pathlib
import re
import socket
import subprocess
import sys
import time
import urllib.parse
import urllib.request

DEFAULT_HOST = "127.0.0.1"
# Godot's editor language server. `editor_settings` can move it, so the port is an argument.
DEFAULT_PORT = 6005
DEFAULT_TIMEOUT = 12.0
GDSCRIPT_SUFFIX = ".gd"
LANGUAGE_ID = "gdscript"
# LSP DiagnosticSeverity. The engine's warnings are errors in `project.godot`, so 2 fails too.
SEVERITY_NAMES = {1: "error", 2: "warning", 3: "info", 4: "hint"}
FAILING_SEVERITIES = frozenset({1, 2})
# The JSON-RPC wire format LSP speaks: a length header, a blank line, then the body.
HEADER_TERMINATOR = b"\r\n\r\n"
READ_CHUNK = 65536
# How many server-initiated messages to swallow while waiting for each answer. Godot opens the
# session with a `gdscript/capabilities` notification hundreds of kilobytes long, so a client that
# assumed the first message was its own reply would deadlock on its first call.
MAX_SERVER_MESSAGES = 400
# A socket timeout of zero means "do not block", not "do not wait", so the last slice of a budget is
# always a real wait - otherwise the tool reports a server that is slow as a server that is absent.
MIN_READ_TIMEOUT = 0.05
EXIT_CLEAN = 0
EXIT_DIAGNOSTIC = 1
EXIT_UNJUDGEABLE = 2
# The two shapes Godot answers with when a name is not in its index yet: an unknown type, and an
# identifier it could not resolve. Both quote the name, which is what ties the diagnostic to a
# `class_name` on disk instead of to a real mistake in the edited file.
STALE_TYPE_MARKERS = ("Could not find type", "not declared in the current scope")
# KINDS: the shape decides - a class name reaches const/enum/static, a call needs a func.
CLASS_MEMBER_PATTERNS = (
    re.compile(r'Cannot find member "([A-Za-z_][A-Za-z0-9_]*)" in base "([A-Za-z_][A-Za-z0-9_]*)"'),
)
CLASS_STATIC_FUNCTION_PATTERNS = (
    re.compile(
        r'Static function "([A-Za-z_][A-Za-z0-9_]*)\(\)" not found in base "([A-Za-z_][A-Za-z0-9_]*)"'
    ),
)
CLASS_FUNCTION_PATTERNS = (
    re.compile(
        r'Function "([A-Za-z_][A-Za-z0-9_]*)\(\)" not found in base '
        r"([A-Za-z_][A-Za-z0-9_]*(?:\.[A-Za-z_][A-Za-z0-9_]*)*)"
    ),
)
INSTANCE_PROPERTY_PATTERNS = (
    re.compile(
        r'The property "([A-Za-z_][A-Za-z0-9_]*)" is not present on the inferred type '
        r'"([A-Za-z_][A-Za-z0-9_]*)"'
    ),
)
INSTANCE_METHOD_PATTERNS = (
    re.compile(
        r'The method "([A-Za-z_][A-Za-z0-9_]*)\(\)" is not present on the inferred type '
        r'"([A-Za-z_][A-Za-z0-9_]*)"'
    ),
)
KIND_CLASS_MEMBER = frozenset({"const", "enum", "static var", "static func"})
KIND_CLASS_FUNCTION = frozenset({"static func"})
KIND_ANY_FUNCTION = frozenset({"func", "static func"})
KIND_INSTANCE_PROPERTY = frozenset(
    {"var", "const", "enum", "signal", "static var", "func", "static func"}
)
KIND_INSTANCE_METHOD = frozenset({"func", "static func"})
MEMBER_SHAPES = (
    (CLASS_MEMBER_PATTERNS, KIND_CLASS_MEMBER),
    (CLASS_STATIC_FUNCTION_PATTERNS, KIND_CLASS_FUNCTION),
    (CLASS_FUNCTION_PATTERNS, KIND_ANY_FUNCTION),
    (INSTANCE_PROPERTY_PATTERNS, KIND_INSTANCE_PROPERTY),
    (INSTANCE_METHOD_PATTERNS, KIND_INSTANCE_METHOD),
)
CLASS_NAME_DECLARATION = re.compile(r"^[ \t]*class_name[ \t]+([A-Za-z_][A-Za-z0-9_]*)", re.MULTILINE)
# TOP LEVEL: an indented declaration is a local or inner member, not the base the server meant.
MEMBER_DECLARATION = re.compile(
    r"^(?:@[A-Za-z_][A-Za-z0-9_]*(?:\([^)\n]*\))?[ \t]+)*"
    r"(?P<static>static[ \t]+)?"
    r"(?P<kind>func|var|const|signal|enum)[ \t]+(?P<name>[A-Za-z_][A-Za-z0-9_]*)",
    re.MULTILINE,
)
# ENUM: an anonymous `enum { A, B }` declares its enumerators as constants of the class.
ANONYMOUS_ENUM = re.compile(r"^enum[ \t]*\{([^}]*)\}", re.MULTILINE)
# ENUM: an entry opens with its name, so `GREEN = RED` names GREEN and not RED.
ENUMERATOR = re.compile(r"([A-Za-z_][A-Za-z0-9_]*)")
QUOTED_IDENTIFIER = re.compile(r'"([A-Za-z_][A-Za-z0-9_]*)"')
# Scripts that are not this checkout's own: an `addons/` copy of a library declares names the
# project does not own, and a `Trash/` or generated tree is not what an edit was judged against.
FOREIGN_DIRECTORIES = frozenset({"addons", "Trash", ".git", ".godot", "reports", "Playground"})


class LspUnavailable(RuntimeError):
    """The question could not be asked: no server, or one that never answered."""


def frame(message: dict[str, object]) -> bytes:
    """One JSON-RPC message in the LSP transport encoding."""
    body = json.dumps(message).encode("utf-8")
    return b"Content-Length: " + str(len(body)).encode("ascii") + HEADER_TERMINATOR + body


def read_chunk(sock: socket.socket, deadline: float | None) -> bytes:
    """One `recv`, with the socket's own timeout trimmed to what is left of `deadline`.

    Without this the socket keeps the full timeout it was given once, so a server that trickled a
    byte per interval could hold a call open for `timeout` times the number of messages rather than
    for `timeout`. A caller that passed no deadline keeps the socket's configured timeout.
    """
    if deadline is not None:
        sock.settimeout(max(MIN_READ_TIMEOUT, deadline - time.monotonic()))
    return sock.recv(READ_CHUNK)


def read_message(
    sock: socket.socket, pending: bytes, deadline: float | None = None
) -> tuple[dict[str, object], bytes]:
    """The next complete message plus whatever followed it.

    `pending` is carried in and out because one `recv` can return the tail of a message and the
    head of the next: a parser that discarded the remainder would drop the answer it was waiting
    for whenever the server batched two notifications together.
    """
    buffer = pending
    while HEADER_TERMINATOR not in buffer:
        chunk = read_chunk(sock, deadline)
        if not chunk:
            raise LspUnavailable("the language server closed the connection")
        buffer += chunk
    head, rest = buffer.split(HEADER_TERMINATOR, 1)
    length = 0
    for line in head.split(b"\r\n"):
        if line.lower().startswith(b"content-length:"):
            try:
                length = int(line.split(b":", 1)[1])
            except ValueError as error:
                raise LspUnavailable(f"unreadable Content-Length header: {head!r}") from error
    if length <= 0:
        raise LspUnavailable(f"message with no Content-Length header: {head!r}")
    while len(rest) < length:
        chunk = read_chunk(sock, deadline)
        if not chunk:
            raise LspUnavailable("the language server closed mid-message")
        rest += chunk
    try:
        message = json.loads(rest[:length])
    except json.JSONDecodeError as error:
        raise LspUnavailable(f"unreadable message body: {error}") from error
    if not isinstance(message, dict):
        raise LspUnavailable(f"message body is not an object: {message!r}")
    return message, rest[length:]


def to_path(uri: str) -> pathlib.Path:
    """The filesystem path behind a `file://` URI.

    A checkout path with a space arrives percent-encoded and `Path` will not open it, and the
    drive letter sits behind a leading slash on Windows, so both are undone the way the standard
    library does it rather than by a hand-rolled slice that only fits one platform.
    """
    split = urllib.parse.urlsplit(uri)
    raw = urllib.request.url2pathname(urllib.parse.unquote(split.path))
    if split.netloc:
        return pathlib.Path(f"//{split.netloc}{raw}")
    return pathlib.Path(raw)


def connect(host: str, port: int, timeout: float) -> socket.socket:
    """A socket to the editor's language server, or a refusal that names the way out."""
    try:
        return socket.create_connection((host, port), timeout=timeout)
    except OSError as error:
        raise LspUnavailable(
            f"no language server on {host}:{port} ({error}) - open the Godot editor, or use "
            "`pwsh -File Tools/quick_check.ps1 -Compile`, which starts its own engine"
        ) from error


def await_id(
    sock: socket.socket, pending: bytes, wanted: int, timeout: float
) -> tuple[dict[str, object], bytes]:
    """Read until the response carrying `wanted` arrives, answering any server request first.

    A server-initiated request carries both `id` and `method` and is answered with a null result:
    leaving it unanswered stalls Godot before it opens a file, which reads as a hung tool.
    """
    deadline = time.monotonic() + timeout
    seen = 0
    while time.monotonic() < deadline and seen < MAX_SERVER_MESSAGES:
        seen += 1
        message, pending = read_message(sock, pending, deadline)
        if "method" in message and "id" in message:
            sock.sendall(frame({"jsonrpc": "2.0", "id": message["id"], "result": None}))
            continue
        if message.get("id") == wanted:
            return message, pending
    raise LspUnavailable(f"no answer to request {wanted} within {timeout:g}s")


def open_files(
    sock: socket.socket,
    pending: bytes,
    files: list[pathlib.Path],
    timeout: float,
    opened: list[pathlib.Path],
) -> tuple[dict[pathlib.Path, list[dict[str, object]]], list[pathlib.Path]]:
    """Open each file and collect the diagnostics the server publishes for it.

    Every file is opened before the first read, because Godot publishes per file and a client that
    read one at a time would pay the timeout once per file instead of once for the batch.

    Results are keyed by the resolved path, never by the URI: Godot publishes
    `file:///C%3A/...` while `Path.as_uri()` writes `file:///C:/...`, so matching on the URI would
    answer "clean" for every file it silently failed to find. The paths that never answered come
    back beside the results, because a caller that treated one as clean would print the false PASS
    this tool exists to prevent.

    `opened` collects the documents actually sent, in order, so the caller closes exactly what it
    borrowed: a `didClose` for a file this client never opened is a message about someone else's
    document.
    """
    targets: dict[pathlib.Path, str] = {path.resolve(): path.resolve().as_uri() for path in files}
    results: dict[pathlib.Path, list[dict[str, object]]] = {path: [] for path in targets}
    for path, uri in targets.items():
        text = path.read_text(encoding="utf-8", errors="replace")
        message = {
            "jsonrpc": "2.0",
            "method": "textDocument/didOpen",
            "params": {
                "textDocument": {
                    "uri": uri,
                    "languageId": LANGUAGE_ID,
                    "version": 1,
                    "text": text,
                }
            },
        }
        sock.sendall(frame(message))
        opened.append(path)
    deadline = time.monotonic() + timeout
    answered: set[pathlib.Path] = set()
    seen = 0
    while time.monotonic() < deadline and len(answered) < len(targets) and seen < MAX_SERVER_MESSAGES:
        seen += 1
        try:
            message, pending = read_message(sock, pending, deadline)
        except (LspUnavailable, OSError):
            break
        if "method" in message and "id" in message:
            sock.sendall(frame({"jsonrpc": "2.0", "id": message["id"], "result": None}))
            continue
        if message.get("method") != "textDocument/publishDiagnostics":
            continue
        params = message.get("params")
        if not isinstance(params, dict):
            continue
        try:
            path = to_path(str(params.get("uri", ""))).resolve()
        except (OSError, ValueError):
            continue
        if path not in targets:
            continue
        published = params.get("diagnostics")
        # A payload this client cannot read is not an all-clear. Leaving the file unanswered keeps
        # the summary and the exit code telling the same story: the server sent something, and it
        # was not a verdict this tool can stand behind.
        if not isinstance(published, list):
            continue
        results[path] = [entry for entry in published if isinstance(entry, dict)]
        answered.add(path)
    return results, [path for path in targets if path not in answered]


def close_documents(sock: socket.socket, opened: list[pathlib.Path]) -> None:
    """Tell the server every document this call opened is done with.

    The server belongs to the editor, not to this tool, so dropping the socket without a
    `didClose` leaves the document open in its workspace and the next run opens it again. Sent
    best-effort, and without a `shutdown`/`exit` handshake: the editor goes on using that server
    after this process exits, so the only thing owed to it is the documents this call borrowed.
    """
    for path in opened:
        try:
            sock.sendall(
                frame(
                    {
                        "jsonrpc": "2.0",
                        "method": "textDocument/didClose",
                        "params": {"textDocument": {"uri": path.resolve().as_uri()}},
                    }
                )
            )
        except OSError:
            return


def severity_of(diagnostic: dict[str, object]) -> int:
    """The numeric LSP severity, defaulting to error when a server omits one.

    Defaulting to the failing side is deliberate: a diagnostic nobody labelled is still something
    the server thought worth sending, so treating it as a hint would be the false PASS this tool
    exists to avoid.
    """
    try:
        return int(diagnostic.get("severity", 1))  # type: ignore[arg-type]
    except (TypeError, ValueError):
        return 1


def position(diagnostic: dict[str, object]) -> tuple[int, int]:
    """A 1-based (line, column) for the start of a diagnostic's range.

    The LSP counts both from zero; every other address in this repository (`Docs/symbols.tsv`, a
    `res://x.gd:12` in a compiler message) counts from one, so the conversion happens here.
    """
    span = diagnostic.get("range")
    if not isinstance(span, dict):
        return (1, 1)
    point = span.get("start")
    if not isinstance(point, dict):
        return (1, 1)
    try:
        return (int(point.get("line", 0)) + 1, int(point.get("character", 0)) + 1)  # type: ignore[arg-type]
    except (TypeError, ValueError):
        return (1, 1)


def changed_gd_files(root: pathlib.Path) -> list[pathlib.Path]:
    """The `.gd` files the working tree changed, tracked and untracked alike.

    The inner loop is "what did this edit touch", and git is the only list that answers it without
    a guess. A tree with no history answers empty rather than failing, because naming the files is
    then the caller's job and an error code would read as a broken tool.
    """
    listings: list[str] = []
    for arguments in (
        ["diff", "--name-only", "HEAD"],
        ["ls-files", "--others", "--exclude-standard"],
    ):
        done = subprocess.run(
            ["git", "-C", str(root), *arguments],
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
            check=False,
        )
        if done.returncode == 0:
            listings.extend(done.stdout.splitlines())
    found: list[pathlib.Path] = []
    for line in listings:
        relative = line.strip().replace("\\", "/")
        if not relative.endswith(GDSCRIPT_SUFFIX):
            continue
        candidate = (root / relative).resolve()
        if candidate.is_file() and candidate not in found:
            found.append(candidate)
    return found


def label(path: pathlib.Path, root: pathlib.Path) -> str:
    """A path as a reader names it: relative to the checkout, forward slashes.

    Every address in this repository is spelled that way (`res://x.gd:12`, a `Docs/symbols.tsv`
    row), and an absolute Windows path in a one-line verdict is the noise that hides the file.
    """
    try:
        relative = str(path.relative_to(root.resolve()))
    except ValueError:
        relative = str(path)
    return relative.replace("\\", "/")


def declared_class_names(root: pathlib.Path) -> dict[str, pathlib.Path]:
    """Every `class_name` this checkout declares, mapped to the file that declares it."""
    found: dict[str, pathlib.Path] = {}
    for path in sorted(root.rglob(f"*{GDSCRIPT_SUFFIX}")):
        if any(part in FOREIGN_DIRECTORIES for part in path.relative_to(root).parts):
            continue
        try:
            text = path.read_text(encoding="utf-8", errors="replace")
        except OSError:
            continue
        for match in CLASS_NAME_DECLARATION.finditer(text):
            found.setdefault(match.group(1), path)
    return found


def enum_entries(body: str) -> list[str]:
    """The top-level entries of an enum body: the commas inside a value's call do not split it."""
    entries: list[str] = []
    depth = 0
    start = 0
    for index, char in enumerate(body):
        if char in "([{":
            depth += 1
        elif char in ")]}":
            depth = max(0, depth - 1)
        elif char == "," and depth == 0:
            entries.append(body[start:index])
            start = index + 1
    entries.append(body[start:])
    return entries


def declares_member(path: pathlib.Path, member: str, kinds: frozenset[str]) -> bool:
    """Whether the file declares that member at its top level with one of the given kinds.

    Only an unindented declaration counts: a local variable or an inner class member is not what
    an answer about a base class is talking about. The kind has to match the shape the engine
    answered with - calling a constant is a real mistake even on a fresh editor - and an anonymous
    `enum { A, B }` declares its enumerators as constants.
    """
    try:
        text = path.read_text(encoding="utf-8", errors="replace")
    except OSError:
        return False
    for match in MEMBER_DECLARATION.finditer(text):
        if match.group("name") != member:
            continue
        prefix = "static " if match.group("static") is not None else ""
        if prefix + match.group("kind") in kinds:
            return True
    if "enum" in kinds:
        commentless = re.sub(r"#[^\n]*", "", text)
        for body in ANONYMOUS_ENUM.findall(commentless):
            for entry in enum_entries(body):
                match = ENUMERATOR.match(entry.strip())
                if match is not None and match.group(1) == member:
                    return True
    return False


def stale_notes(
    path: pathlib.Path,
    message: str,
    declaration: dict[str, pathlib.Path],
    root: pathlib.Path,
) -> list[str]:
    """The notes excusing one failing diagnostic as a stale index, empty when it is a real one.

    A type the checkout declares and the server has not indexed, or a member that type declares on
    disk which the indexed copy predates: the second is what a constant or function added to an
    existing class looks like to an editor holding the previous parse.
    """
    if any(marker in message for marker in STALE_TYPE_MARKERS):
        return [
            f"godot_lsp_check: {label(path, root)}: '{name}' is declared in "
            f"{label(declaration[name], root)}, which the running editor has not indexed yet "
            "- run `godot --headless --path . --import` (it rescans the class cache) and "
            "refocus the editor"
            for name in QUOTED_IDENTIFIER.findall(message)
            if name in declaration
        ]
    for patterns, kinds in MEMBER_SHAPES:
        for pattern in patterns:
            match = pattern.search(message)
            if match is None:
                continue
            member, base = match.group(1), match.group(2)
            declared = declaration.get(base)
            if declared is not None and declares_member(declared, member, kinds):
                return [
                    (
                        f"godot_lsp_check: {label(path, root)}: '{base}.{member}' is declared in "
                        f"{label(declared, root)}, and the running editor is judging an older parse "
                        "of it - run `godot --headless --path . --import` (it rescans the class "
                        "cache) and refocus the editor"
                    )
                ]
    return []


def stale_class_cache(
    results: dict[pathlib.Path, list[dict[str, object]]], root: pathlib.Path
) -> list[str]:
    """The failing diagnostics that are only the editor's index lagging behind the disk.

    One line per stale diagnostic, and nothing at all as soon as a single failing diagnostic is
    not one of them: a run with a genuine error beside a stale one has to stay a failing run, or
    the real mistake is excused by the name the server had not indexed yet.
    """
    failing: list[tuple[pathlib.Path, str]] = [
        (path, str(diagnostic.get("message", "")))
        for path in sorted(results)
        for diagnostic in results[path]
        if severity_of(diagnostic) in FAILING_SEVERITIES
    ]
    stale_shaped = [
        (path, message)
        for path, message in failing
        if any(marker in message for marker in STALE_TYPE_MARKERS)
        or any(
            pattern.search(message)
            for patterns, _kinds in MEMBER_SHAPES
            for pattern in patterns
        )
    ]
    if not stale_shaped or len(stale_shaped) != len(failing):
        return []
    declaration = declared_class_names(root)
    lines: list[str] = []
    for path, message in stale_shaped:
        notes = stale_notes(path, message, declaration, root)
        if not notes:
            return []
        lines.extend(notes)
    return lines


def report(results: dict[pathlib.Path, list[dict[str, object]]], root: pathlib.Path) -> tuple[list[str], int]:
    """One `path:line:column: severity: message` line per failing diagnostic, plus their count."""
    lines: list[str] = []
    failures = 0
    for path in sorted(results):
        name = label(path, root)
        for diagnostic in results[path]:
            severity = severity_of(diagnostic)
            if severity not in FAILING_SEVERITIES:
                continue
            failures += 1
            line, column = position(diagnostic)
            message = " ".join(str(diagnostic.get("message", "")).split())
            lines.append(
                f"{name}:{line}:{column}: {SEVERITY_NAMES.get(severity, 'diagnostic')}: {message}"
            )
    return lines, failures


def parse_arguments(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Typecheck edited .gd files through Godot's LSP.")
    parser.add_argument("paths", nargs="*", help="Files to judge; omit for the working-tree .gd files.")
    parser.add_argument(
        "--root",
        type=pathlib.Path,
        default=None,
        help="The checkout (default: this file's parent).",
    )
    parser.add_argument("--host", default=DEFAULT_HOST, help=f"The LSP host (default {DEFAULT_HOST}).")
    parser.add_argument(
        "--port", type=int, default=DEFAULT_PORT, help=f"The LSP port (default {DEFAULT_PORT})."
    )
    parser.add_argument(
        "--timeout", type=float, default=DEFAULT_TIMEOUT, help="Seconds to wait (default 12)."
    )
    parser.add_argument("--json", action="store_true", help="Emit the diagnostics as JSON.")
    return parser.parse_args(argv)


def judge(
    root: pathlib.Path, files: list[pathlib.Path], host: str, port: int, timeout: float
) -> tuple[dict[pathlib.Path, list[dict[str, object]]], list[pathlib.Path]]:
    """The whole exchange with one server: initialize, open every file, collect every answer."""
    sock = connect(host, port, timeout)
    opened: list[pathlib.Path] = []
    try:
        sock.settimeout(timeout)
        request = {
            "jsonrpc": "2.0",
            "id": 1,
            "method": "initialize",
            "params": {"processId": None, "rootUri": root.as_uri(), "capabilities": {}},
        }
        sock.sendall(frame(request))
        reply, pending = await_id(sock, b"", 1, timeout)
        if "error" in reply:
            raise LspUnavailable(f"initialize refused: {reply['error']}")
        sock.sendall(frame({"jsonrpc": "2.0", "method": "initialized", "params": {}}))
        return open_files(sock, pending, files, timeout, opened)
    finally:
        close_documents(sock, opened)
        sock.close()


def main(argv: list[str] | None = None) -> int:
    arguments = parse_arguments(sys.argv[1:] if argv is None else argv)
    # A timeout of zero is a non-blocking socket, not a patient one, and a negative one is a crash
    # inside the standard library - either would report "no server" about a server that is running.
    if arguments.timeout <= 0:
        print(
            f"godot_lsp_check: --timeout must be a positive number of seconds, got "
            f"{arguments.timeout:g}",
            file=sys.stderr,
        )
        return EXIT_UNJUDGEABLE
    root = (arguments.root or pathlib.Path(__file__).resolve().parent.parent).resolve()
    if not root.is_dir():
        print(f"godot_lsp_check: not a directory: {root}", file=sys.stderr)
        return EXIT_UNJUDGEABLE
    files = (
        [(root / relative).resolve() for relative in arguments.paths]
        if arguments.paths
        else changed_gd_files(root)
    )
    # Naming one file twice asks one question, so it is counted once: a summary reading "2 file(s)"
    # for a single file makes a reader distrust every other number in it.
    files = list(dict.fromkeys(files))
    missing = [path for path in files if not path.is_file()]
    if missing:
        for path in missing:
            print(f"godot_lsp_check: no such file: {path}", file=sys.stderr)
        return EXIT_UNJUDGEABLE
    # The server indexes GDScript; opening anything else asks it a question it does not answer, and
    # a silent "clean" for a `.py` or a `.json` would be a verdict on a file no gate compiles.
    foreign = [path for path in files if path.suffix.lower() != GDSCRIPT_SUFFIX]
    if foreign:
        for path in foreign:
            print(f"godot_lsp_check: not a {GDSCRIPT_SUFFIX} file: {path}", file=sys.stderr)
        return EXIT_UNJUDGEABLE
    if not files:
        print("godot_lsp_check: no .gd file to judge (name the files, or edit one)", file=sys.stderr)
        return EXIT_UNJUDGEABLE

    try:
        results, unanswered = judge(root, files, arguments.host, arguments.port, arguments.timeout)
    except LspUnavailable as error:
        print(f"godot_lsp_check: cannot judge: {error}", file=sys.stderr)
        return EXIT_UNJUDGEABLE
    except OSError as error:
        print(f"godot_lsp_check: cannot judge: {error}", file=sys.stderr)
        return EXIT_UNJUDGEABLE

    lines, failures = report(results, root)
    stale = stale_class_cache(results, root)
    if arguments.json:
        payload = {
            "files": [
                {"path": str(path), "diagnostics": diagnostics}
                for path, diagnostics in sorted(results.items())
            ],
            "failures": failures,
            "unanswered": [str(path) for path in unanswered],
            "stale_cache": stale,
        }
        print(json.dumps(payload, indent=2))
    else:
        for line in lines:
            print(line)
        # A file the server never answered for is a question that went unanswered, never a clean
        # file: the summary has to say the same thing the exit code does, or the two disagree about
        # whether the edit was looked at.
        for path in unanswered:
            print(f"godot_lsp_check: no diagnostics published for {path}", file=sys.stderr)
        if stale:
            for line in stale:
                print(line, file=sys.stderr)
        elif unanswered:
            print(
                f"godot_lsp_check: {len(files)} file(s), {len(unanswered)} unanswered, "
                f"{failures} failing diagnostic(s)"
            )
        else:
            verb = f"{failures} failing diagnostic(s)" if failures else "clean"
            print(f"godot_lsp_check: {len(files)} file(s), {verb}")
    # Both refusals are the same promise in two shapes: no verdict was reached, so no caller may
    # read the run as a pass. The stale-cache one has already said why.
    if stale or unanswered:
        return EXIT_UNJUDGEABLE
    return EXIT_DIAGNOSTIC if failures else EXIT_CLEAN


if __name__ == "__main__":
    sys.exit(main())
