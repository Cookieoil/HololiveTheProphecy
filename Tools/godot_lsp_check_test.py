#!/usr/bin/env python3
"""Regression suite for Tools/godot_lsp_check.py - the typecheck asked of Godot's language server.

    python Tools/godot_lsp_check_test.py

Why this exists: the tool's whole value is that its verdict equals the compile gate's, so the
direction that matters is the one where it says "clean" when it did not actually look. Each case
is pinned there:

  * the transport - two messages arriving in one `recv` must both be parsed, because a parser that
    dropped the remainder would lose the answer it was waiting for;
  * the match - Godot publishes `file:///C%3A/...` while `Path.as_uri()` writes `file:///C:/...`,
    and a client comparing the two as strings answers "clean" for every file it never found;
  * the silence - a file the server never published for is a question that went unanswered, which
    is exit 2 and never exit 0;
  * the severity - `project.godot` raises warnings to errors, so severity 2 must fail the run
    exactly as it fails `check_scripts.gd`, while a hint changes nothing;
  * the absence - no server on the port is exit 2 naming the engine fallback, not a green tick;
  * the stale cache - a `class_name` this checkout declares but the running editor has not indexed,
    or a member that class declares on disk which the indexed copy predates, is exit 2 naming the
    declaring file, never a red mark, while a name no file declares - or any genuine error beside a
    stale one - still fails the run; an indented local variable is not a declaration, and the kind
    has to fit the shape (a class name reaches const/enum/static, a call needs a function);
  * the budget - a `--timeout` that cannot be waited on is refused, never reported as an absent
    server, and a diagnostics body that is not a list is unanswered rather than an all-clear.

A fake server on an ephemeral loopback port stands in for the editor, so the suite runs headless
and needs neither Godot nor an open project.
"""

from __future__ import annotations

import contextlib
import importlib.util
import io
import json
import pathlib
import shutil
import socket
import subprocess
import tempfile
import threading
import urllib.parse
MODULE = pathlib.Path(__file__).with_name("godot_lsp_check.py")
WORK = pathlib.Path(tempfile.mkdtemp(prefix="godot-lsp-check-test-"))

spec = importlib.util.spec_from_file_location("godot_lsp_check", MODULE)
if spec is None or spec.loader is None:
    raise SystemExit(f"cannot load {MODULE}")
lsp = importlib.util.module_from_spec(spec)
spec.loader.exec_module(lsp)

results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def finish() -> int:
    failed = [entry for entry in results if not entry[1]]
    for name, ok, detail in results:
        print(f"  {'ok  ' if ok else 'FAIL'} {name}" + (f" - {detail}" if detail and not ok else ""))
    print(f"\n{len(results) - len(failed)}/{len(results)} checks passed")
    return 1 if failed else 0


def scratch(name: str, files: dict[str, str]) -> pathlib.Path:
    """A scratch checkout with the given files, rebuilt fresh per case."""
    root = WORK / name
    if root.exists():
        shutil.rmtree(root)
    for relative, text in files.items():
        target = root / relative
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(text, encoding="utf-8")
    return root


def run_cli(arguments: list[str]) -> tuple[int, str, str]:
    """The tool's real `main`, with its streams captured instead of printed."""
    out, err = io.StringIO(), io.StringIO()
    with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
        code = lsp.main(arguments)
    return code, out.getvalue(), err.getvalue()


class FakeServer(threading.Thread):
    """A language server on an ephemeral loopback port, in the shape Godot answers in.

    It sends a server-initiated *request* before its `initialize` reply and a large notification
    after it, because that is the sequence a real server uses to make a naive client deadlock: a
    client that assumed the first message was its own reply would stall here too.
    """

    def __init__(self, publish, *, answer_uri=None, silent=False, refuse_initialize=False):
        super().__init__(daemon=True)
        self.publish = publish
        self.answer_uri = answer_uri
        self.silent = silent
        self.refuse_initialize = refuse_initialize
        self.answered_request: list[object] = []
        self.seen_methods: list[str] = []
        self.listener = socket.socket()
        self.listener.bind(("127.0.0.1", 0))
        self.listener.listen(1)
        self.port = self.listener.getsockname()[1]

    def run(self) -> None:
        try:
            conn, _ = self.listener.accept()
        except OSError:
            return
        with conn:
            conn.settimeout(5.0)
            pending = b""
            try:
                while True:
                    message, pending = lsp.read_message(conn, pending)
                    method = message.get("method")
                    if isinstance(method, str):
                        self.seen_methods.append(method)
                    if method == "initialize":
                        if self.refuse_initialize:
                            conn.sendall(
                                lsp.frame(
                                    {
                                        "jsonrpc": "2.0",
                                        "id": message["id"],
                                        "error": {"code": -32603, "message": "not today"},
                                    }
                                )
                            )
                            continue
                        conn.sendall(
                            lsp.frame(
                                {"jsonrpc": "2.0", "id": 900, "method": "client/registerCapability"}
                            )
                        )
                        conn.sendall(
                            lsp.frame(
                                {
                                    "jsonrpc": "2.0",
                                    "method": "gdscript/capabilities",
                                    "params": {"native_classes": [{"name": "Node"}]},
                                }
                            )
                        )
                        conn.sendall(
                            lsp.frame(
                                {
                                    "jsonrpc": "2.0",
                                    "id": message["id"],
                                    "result": {"capabilities": {"textDocumentSync": 1}},
                                }
                            )
                        )
                    elif "id" in message and method is None:
                        self.answered_request.append(message.get("id"))
                    elif method == "textDocument/didOpen":
                        uri = str(message["params"]["textDocument"]["uri"])
                        if self.silent:
                            continue
                        conn.sendall(
                            lsp.frame(
                                {
                                    "jsonrpc": "2.0",
                                    "method": "textDocument/publishDiagnostics",
                                    "params": {"uri": self.answer_uri or uri, "diagnostics": self.publish(uri)},
                                }
                            )
                        )
            except (OSError, lsp.LspUnavailable):
                return

    def __enter__(self) -> FakeServer:
        self.start()
        return self

    def __exit__(self, *_exc) -> None:
        self.listener.close()
        self.join(timeout=5.0)


def diagnostic(severity: int, message: str, line: int = 0, character: int = 0) -> dict[str, object]:
    return {
        "severity": severity,
        "message": message,
        "range": {"start": {"line": line, "character": character}, "end": {"line": line, "character": character + 1}},
    }


FAILING_BODY = "extends Node\n\n\nfunc _ready() -> void:\n\tvar total: int = undefined_thing()\n"


def encode_uri(path: pathlib.Path) -> str:
    """A `file://` URI with its path percent-encoded, the way Godot publishes one."""
    parts = urllib.parse.urlsplit(path.resolve().as_uri())
    return urllib.parse.urlunsplit(
        (parts.scheme, parts.netloc, urllib.parse.quote(parts.path, safe="/"), "", "")
    )


def refused_port() -> int:
    """A port nothing is listening on, so the refusal is real rather than a slow timeout."""
    probe = socket.socket()
    probe.bind(("127.0.0.1", 0))
    port = probe.getsockname()[1]
    probe.close()
    return port


def judge_cli(root: pathlib.Path, port: int, *paths: str, timeout: str = "6") -> list[str]:
    """The argument tail every case after the handshake needs: the root, the port and a budget."""
    return [*paths, "--root", str(root), "--port", str(port), "--timeout", timeout]


def git(root: pathlib.Path, *arguments: str) -> None:
    subprocess.run(
        ["git", "-C", str(root), *arguments],
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        check=False,
    )


def commit(root: pathlib.Path, message: str) -> None:
    git(
        root,
        "-c",
        "user.email=test@example.invalid",
        "-c",
        "user.name=Test",
        "commit",
        "-m",
        message,
    )


def case_transport() -> None:
    """Two messages in one read: the second must come out of the carried remainder."""
    left, right = socket.socketpair()
    try:
        right.sendall(
            lsp.frame({"jsonrpc": "2.0", "id": 1, "result": {}})
            + lsp.frame({"jsonrpc": "2.0", "method": "gdscript/capabilities", "params": {}})
        )
        right.close()
        first, pending = lsp.read_message(left, b"")
        second, _rest = lsp.read_message(left, pending)
    finally:
        left.close()
    check("first message parsed", first.get("id") == 1, repr(first))
    check(
        "a batched second message survives in the remainder",
        second.get("method") == "gdscript/capabilities",
        repr(second),
    )


def case_uri_match() -> None:
    """Godot's percent-encoded URI must still be matched to the file that was opened."""
    root = scratch("uri case", {"Broken.gd": FAILING_BODY})
    encoded = encode_uri(root / "Broken.gd")
    check("the fixture really is encoded", "%" in encoded, encoded)
    check("to_path round-trips an encoded URI", lsp.to_path(encoded) == (root / "Broken.gd").resolve())
    with FakeServer(lambda _uri: [diagnostic(1, "boom", 4, 18)], answer_uri=encoded) as server:
        code, out, err = run_cli(judge_cli(root, server.port, "Broken.gd"))
    check("a percent-encoded answer still matches its file", code == 1, f"{code} {out!r} {err!r}")
    check("the failure is reported at its own address", "Broken.gd:5:19: error: boom" in out, out)
    check(
        "the server's own request was answered",
        900 in server.answered_request,
        str(server.answered_request),
    )


def case_silence() -> None:
    """A file the server never published for is unanswered, never clean."""
    root = scratch("silent", {"Quiet.gd": "extends Node\n"})
    with FakeServer(lambda _uri: [], silent=True) as server:
        code, out, err = run_cli(judge_cli(root, server.port, "Quiet.gd", timeout="2"))
    check("a silent server is exit 2", code == 2, f"{code} {out!r} {err!r}")
    check("the unanswered file is named", "no diagnostics published for" in err, err)
    check("nothing was reported as clean", "clean" not in out, out)


def case_severity() -> None:
    """Warnings are errors in `project.godot`; hints change nothing."""
    root = scratch("severity", {"Mixed.gd": "extends Node\n"})
    published = [diagnostic(2, "declared but never used"), diagnostic(4, "could be const")]
    with FakeServer(lambda _uri: published) as server:
        code, out, _err = run_cli(judge_cli(root, server.port, "Mixed.gd"))
    check("severity 2 fails the run", code == 1, f"{code} {out!r}")
    check("the warning is printed", "warning: declared but never used" in out, out)
    check("a hint does not reach the report", "could be const" not in out, out)
    check("an unlabelled diagnostic defaults to failing", lsp.severity_of({}) == 1)


def case_absence() -> None:
    """No server on the port is a refusal that names the way out."""
    root = scratch("absent", {"Alone.gd": "extends Node\n", "Notes.md": "x\n"})
    code, _out, err = run_cli(judge_cli(root, refused_port(), "Alone.gd", timeout="2"))
    check("a closed port is exit 2", code == 2, f"{code} {err!r}")
    check("the engine fallback is named", "quick_check.ps1 -Compile" in err, err)
    code, out, err = run_cli(judge_cli(root, refused_port(), "Notes.md", timeout="2"))
    check(
        "a file the server cannot index is refused, not passed",
        code == 2 and "not a .gd file" in err and "clean" not in out,
        f"{code} {out!r} {err!r}",
    )


def case_stale_class_cache() -> None:
    """A declared-but-unindexed class is exit 2; a genuinely missing one is still a failure."""
    root = scratch("stale", {
        "NewThing.gd": "class_name NewThing\nextends Node\n",
        "User.gd": "extends Node\n\n\nfunc _ready() -> void:\n\tvar thing: NewThing = null\n",
    })
    check(
        "the declaring file is found on disk",
        lsp.declared_class_names(root).get("NewThing") == root / "NewThing.gd",
        str(lsp.declared_class_names(root)),
    )
    stale = [diagnostic(1, 'Could not find type "NewThing" in the current scope.', 4, 12)]
    with FakeServer(lambda _uri: stale) as server:
        code, out, err = run_cli(judge_cli(root, server.port, "User.gd"))
    check("a class the editor has not indexed is exit 2", code == 2, f"{code} {out!r} {err!r}")
    check(
        "the note names the declaring file and the way out",
        "NewThing.gd" in err and "has not indexed" in err and "--import" in err,
        err,
    )
    check("nothing is reported as clean", "clean" not in out, out)
    with FakeServer(lambda _uri: stale) as server:
        code, out, _err = run_cli([*judge_cli(root, server.port, "User.gd"), "--json"])
    check(
        "the JSON names the stale cache instead of hiding it",
        code == 2 and json.loads(out).get("stale_cache"),
        out,
    )

    nowhere = [diagnostic(1, 'Could not find type "Nowhere" in the current scope.', 4, 12)]
    with FakeServer(lambda _uri: nowhere) as server:
        code, out, err = run_cli(judge_cli(root, server.port, "User.gd"))
    check("a type no file declares is still a failing run", code == 1, f"{code} {out!r} {err!r}")
    check("...and its diagnostic is printed", "Nowhere" in out, out)
    check("...with no stale-cache excuse", "stale" not in err.lower(), err)

    mixed = [
        diagnostic(1, 'Could not find type "NewThing" in the current scope.', 4, 12),
        diagnostic(1, 'Identifier "undefined_thing" not declared in the current scope.', 5, 18),
    ]
    with FakeServer(lambda _uri: mixed) as server:
        code, _out, err = run_cli(judge_cli(root, server.port, "User.gd"))
    check(
        "one genuine error beside a stale name keeps the run failing",
        code == 1 and "undefined_thing" in _out,
        f"{code} {err!r}",
    )

    foreign = scratch("stale-addons", {
        "addons/lib/Lib.gd": "class_name Lib\nextends Node\n",
        "User.gd": "extends Node\n",
    })
    check(
        "an addons/ class is not this checkout's to excuse",
        "Lib" not in lsp.declared_class_names(foreign),
        str(lsp.declared_class_names(foreign)),
    )


def case_stale_member_cache() -> None:
    """The engine's own member wordings: a stale parse is exit 2, a real mistake is still exit 1."""
    root = scratch(
        "stale-member",
        {
            "Palette.gd": (
                "class_name Palette\n"
                "extends Node\n"
                "\n"
                "const SECTION_BG: Color = Color(0.1, 0.1, 0.1)\n"
                "enum {\n"
                "\tRED = 1, # a } brace naming WORDS\n"
                "\tBLUE,\n"
                "\tGREEN = PAIR(ALPHA, BETA),\n"
                "\tYELLOW = NOT_A_MEMBER,\n"
                "}\n"
                "var hp: int = 1\n"
                "var tint: Color = Color.WHITE\n"
                '@warning_ignore("unused_private_class_variable") static var cache: int = 0\n'
                "\n"
                "\n"
                "func refresh() -> void:\n"
                "\tpass\n"
                "\n"
                "\n"
                "static func styled_label() -> Label:\n"
                "\treturn Label.new()\n"
            ),
            "User.gd": "extends Node\n",
        },
    )
    palette = root / "Palette.gd"
    text = palette.read_text(encoding="utf-8")
    check("a top-level const is reachable from the class name", lsp.declares_member(palette, "SECTION_BG", lsp.KIND_CLASS_MEMBER), text)
    check("an annotated static var is a declaration the disk has", lsp.declares_member(palette, "cache", lsp.KIND_CLASS_MEMBER), text)
    check("a static function is reachable from the class name", lsp.declares_member(palette, "styled_label", lsp.KIND_CLASS_FUNCTION), text)
    check("an anonymous enum member is a class constant", lsp.declares_member(palette, "BLUE", lsp.KIND_CLASS_MEMBER), text)
    check("a brace inside an enum comment does not cut the body short", lsp.declares_member(palette, "YELLOW", lsp.KIND_CLASS_MEMBER), text)
    check("an enum value expression is not an enumerator", not lsp.declares_member(palette, "NOT_A_MEMBER", lsp.KIND_CLASS_MEMBER), text)
    check("a call argument in an enum value is not an enumerator", not lsp.declares_member(palette, "ALPHA", lsp.KIND_CLASS_MEMBER), text)
    check("...nor the second argument", not lsp.declares_member(palette, "BETA", lsp.KIND_CLASS_MEMBER), text)
    check("a word in an enum comment is not an enumerator", not lsp.declares_member(palette, "WORDS", lsp.KIND_CLASS_MEMBER), text)
    check("an instance var is not reachable from the class name", not lsp.declares_member(palette, "hp", lsp.KIND_CLASS_MEMBER), text)
    check("...nor is it a function", not lsp.declares_member(palette, "hp", lsp.KIND_CLASS_FUNCTION), text)
    check("...but it is a declaration an instance reaches", lsp.declares_member(palette, "hp", lsp.KIND_INSTANCE_PROPERTY), text)
    check("a method named on an instance is a property access", lsp.declares_member(palette, "refresh", lsp.KIND_INSTANCE_PROPERTY), text)

    member = [diagnostic(1, 'Cannot find member "SECTION_BG" in base "Palette".', 4, 30)]
    with FakeServer(lambda _uri: member) as server:
        code, out, err = run_cli(judge_cli(root, server.port, "User.gd"))
    check("a member the editor has not re-parsed is exit 2", code == 2, f"{code} {out!r} {err!r}")
    check(
        "the note names the member, the declaring file and the way out",
        "Palette.SECTION_BG" in err and "Palette.gd" in err and "--import" in err,
        err,
    )
    check("nothing is reported as clean", "clean" not in out, out)

    static = [diagnostic(1, 'Static function "styled_label()" not found in base "Palette".', 4, 30)]
    with FakeServer(lambda _uri: static) as server:
        code, _out, err = run_cli(judge_cli(root, server.port, "User.gd"))
    check(
        "a new static function is the same lag",
        code == 2 and "Palette.styled_label" in err,
        f"{code} {err!r}",
    )

    annotated = [diagnostic(1, 'Cannot find member "cache" in base "Palette".', 4, 30)]
    with FakeServer(lambda _uri: annotated) as server:
        code, _out, err = run_cli(judge_cli(root, server.port, "User.gd"))
    check(
        "an annotation on the declaration line does not hide it",
        code == 2 and "Palette.cache" in err,
        f"{code} {err!r}",
    )

    called_const = [diagnostic(1, 'Static function "SECTION_BG()" not found in base "Palette".', 4, 30)]
    with FakeServer(lambda _uri: called_const) as server:
        code, out, err = run_cli(judge_cli(root, server.port, "User.gd"))
    check(
        "calling a constant is a failing run, not a stale parse",
        code == 1 and "SECTION_BG" in out,
        f"{code} {out!r} {err!r}",
    )

    called_var = [diagnostic(1, 'Static function "cache()" not found in base "Palette".', 4, 30)]
    with FakeServer(lambda _uri: called_var) as server:
        code, _out, err = run_cli(judge_cli(root, server.port, "User.gd"))
    check("calling a static var is a failing run too", code == 1, f"{code} {err!r}")

    method_on_var = [
        diagnostic(
            1,
            'The method "hp()" is not present on the inferred type "Palette" '
            "(but may be present on a subtype).",
            4,
            30,
        )
    ]
    with FakeServer(lambda _uri: method_on_var) as server:
        code, _out, err = run_cli(judge_cli(root, server.port, "User.gd"))
    check("calling an instance var as a method is a failing run", code == 1, f"{code} {err!r}")

    enum_member = [diagnostic(1, 'Cannot find member "BLUE" in base "Palette".', 4, 30)]
    with FakeServer(lambda _uri: enum_member) as server:
        code, _out, err = run_cli(judge_cli(root, server.port, "User.gd"))
    check(
        "an anonymous enum enumerator is a stale member like a const",
        code == 2 and "Palette.BLUE" in err,
        f"{code} {err!r}",
    )

    comment_word = [diagnostic(1, 'Cannot find member "WORDS" in base "Palette".', 4, 30)]
    with FakeServer(lambda _uri: comment_word) as server:
        code, _out, err = run_cli(judge_cli(root, server.port, "User.gd"))
    check("a word inside an enum comment is still a failing run", code == 1, f"{code} {err!r}")

    static_as_value = [diagnostic(1, 'Cannot find member "styled_label" in base "Palette".', 4, 30)]
    with FakeServer(lambda _uri: static_as_value) as server:
        code, _out, err = run_cli(judge_cli(root, server.port, "User.gd"))
    check(
        "a static function named as a member value is a stale parse",
        code == 2 and "Palette.styled_label" in err,
        f"{code} {err!r}",
    )

    super_call = [diagnostic(1, 'Function "refresh()" not found in base Palette.', 4, 30)]
    with FakeServer(lambda _uri: super_call) as server:
        code, _out, err = run_cli(judge_cli(root, server.port, "User.gd"))
    check(
        "a function missing on an unquoted base is a stale parse",
        code == 2 and "Palette.refresh" in err,
        f"{code} {err!r}",
    )

    property_lag = [
        diagnostic(
            1,
            'The property "tint" is not present on the inferred type "Palette" '
            "(but may be present on a subtype).",
            4,
            30,
        )
    ]
    with FakeServer(lambda _uri: property_lag) as server:
        code, _out, err = run_cli(judge_cli(root, server.port, "User.gd"))
    check(
        "a property missing on the inferred type is the same lag",
        code == 2 and "Palette.tint" in err,
        f"{code} {err!r}",
    )

    method_value_lag = [
        diagnostic(
            1,
            'The property "refresh" is not present on the inferred type "Palette" '
            "(but may be present on a subtype).",
            4,
            30,
        )
    ]
    with FakeServer(lambda _uri: method_value_lag) as server:
        code, _out, err = run_cli(judge_cli(root, server.port, "User.gd"))
    check(
        "a method named as an instance property is a stale parse too",
        code == 2 and "Palette.refresh" in err,
        f"{code} {err!r}",
    )

    enum_argument = [diagnostic(1, 'Cannot find member "BETA" in base "Palette".', 4, 30)]
    with FakeServer(lambda _uri: enum_argument) as server:
        code, _out, err = run_cli(judge_cli(root, server.port, "User.gd"))
    check(
        "an enum call argument is still a failing run",
        code == 1,
        f"{code} {err!r}",
    )

    method_lag = [
        diagnostic(
            1,
            'The method "refresh()" is not present on the inferred type "Palette" '
            "(but may be present on a subtype).",
            4,
            30,
        )
    ]
    with FakeServer(lambda _uri: method_lag) as server:
        code, _out, err = run_cli(judge_cli(root, server.port, "User.gd"))
    check(
        "a method missing on the inferred type is the same lag",
        code == 2 and "Palette.refresh" in err,
        f"{code} {err!r}",
    )

    through_class = [diagnostic(1, 'Cannot find member "hp" in base "Palette".', 4, 30)]
    with FakeServer(lambda _uri: through_class) as server:
        code, out, err = run_cli(judge_cli(root, server.port, "User.gd"))
    check(
        "an instance var read through the class name stays a failing run",
        code == 1 and "hp" in out,
        f"{code} {out!r} {err!r}",
    )
    check("...with no stale-cache excuse", "older parse" not in err, err)

    typo = [diagnostic(1, 'Cannot find member "SECTON_BG" in base "Palette".', 4, 30)]
    with FakeServer(lambda _uri: typo) as server:
        code, out, err = run_cli(judge_cli(root, server.port, "User.gd"))
    check("a member no file declares is still a failing run", code == 1, f"{code} {out!r} {err!r}")
    check("...and its diagnostic is printed", "SECTON_BG" in out, out)
    check("...with no stale-cache excuse", "older parse" not in err, err)

    buried = scratch(
        "stale-member-local",
        {
            "Palette.gd": (
                "class_name Palette\n"
                "extends Node\n"
                "\n"
                "\n"
                "func _ready() -> void:\n"
                "\tvar SECTION_BG: int = 1\n"
            ),
            "User.gd": "extends Node\n",
        },
    )
    buried_diagnostic = [diagnostic(1, 'Cannot find member "SECTION_BG" in base "Palette".', 4, 30)]
    with FakeServer(lambda _uri: buried_diagnostic) as server:
        code, _out, err = run_cli(judge_cli(buried, server.port, "User.gd"))
    check("a local variable is not a member declaration", code == 1, f"{code} {err!r}")

    mixed = [
        diagnostic(1, 'Cannot find member "SECTION_BG" in base "Palette".', 4, 30),
        diagnostic(1, 'Identifier "undefined_thing" not declared in the current scope.', 5, 18),
    ]
    with FakeServer(lambda _uri: mixed) as server:
        code, _out, err = run_cli(judge_cli(root, server.port, "User.gd"))
    check(
        "one genuine error beside a stale member keeps the run failing",
        code == 1,
        f"{code} {err!r}",
    )

    both = [
        diagnostic(1, 'Could not find type "Palette" in the current scope.', 3, 12),
        diagnostic(1, 'Cannot find member "SECTION_BG" in base "Palette".', 4, 30),
    ]
    with FakeServer(lambda _uri: both) as server:
        code, _out, err = run_cli(judge_cli(root, server.port, "User.gd"))
    check(
        "a stale class beside a stale member is one unjudgeable run",
        code == 2 and "has not indexed" in err and "older parse" in err,
        f"{code} {err!r}",
    )


def case_bad_timeout() -> None:
    """A budget that cannot be waited on is refused, not blamed on the server."""
    root = scratch("timeout", {"Alone.gd": "extends Node\n"})
    for bad in ("0", "-1"):
        code, out, err = run_cli(judge_cli(root, refused_port(), "Alone.gd", timeout=bad))
        check(
            f"--timeout {bad} is unjudgeable, never a diagnostic verdict",
            code == 2 and "positive number of seconds" in err,
            f"{code} {out!r} {err!r}",
        )
        check(
            f"--timeout {bad} does not blame the server",
            "no language server" not in err and "Traceback" not in err,
            err,
        )


def case_malformed_payload() -> None:
    """A diagnostics payload that is not a list is unanswered, never an all-clear."""
    root = scratch("malformed", {"Odd.gd": "extends Node\n"})
    with FakeServer(lambda _uri: None) as server:
        code, out, err = run_cli(judge_cli(root, server.port, "Odd.gd", timeout="1"))
    check("an unreadable payload is exit 2", code == 2, f"{code} {out!r} {err!r}")
    check("the file is named as unanswered", "no diagnostics published for" in err, err)
    check("nothing was reported as clean", "clean" not in out, out)


def case_duplicates() -> None:
    """The same file named twice is one question, and the summary counts it once."""
    root = scratch("duplicate", {"Twice.gd": "extends Node\n"})
    with FakeServer(lambda _uri: []) as server:
        code, out, err = run_cli(judge_cli(root, server.port, "Twice.gd", "Twice.gd"))
    check("a repeated path still runs clean", code == 0, f"{code} {out!r} {err!r}")
    check("the file is counted once", "1 file(s), clean" in out, out)


def case_did_close() -> None:
    """A document opened against the editor's server is closed again before the socket drops."""
    root = scratch("didclose", {"Borrow.gd": "extends Node\n"})
    with FakeServer(lambda _uri: []) as server:
        code, out, err = run_cli(judge_cli(root, server.port, "Borrow.gd"))
    check("the run is clean", code == 0, f"{code} {out!r} {err!r}")
    check(
        "the document was opened",
        "textDocument/didOpen" in server.seen_methods,
        str(server.seen_methods),
    )
    check(
        "the document was closed again",
        "textDocument/didClose" in server.seen_methods,
        str(server.seen_methods),
    )


def case_initialize_refused() -> None:
    """A server that refuses the handshake is unjudgeable, and is told about no documents."""
    root = scratch("refused", {"Never.gd": "extends Node\n"})
    with FakeServer(lambda _uri: [], refuse_initialize=True) as server:
        code, out, err = run_cli(judge_cli(root, server.port, "Never.gd"))
    check("a refused handshake is exit 2", code == 2, f"{code} {out!r} {err!r}")
    check("the refusal is named", "initialize refused" in err, err)
    check(
        "no document was opened",
        "textDocument/didOpen" not in server.seen_methods,
        str(server.seen_methods),
    )
    check(
        "no document was closed either",
        "textDocument/didClose" not in server.seen_methods,
        str(server.seen_methods),
    )


def case_json() -> None:
    """`--json` answers the same verdict in a shape a caller can read."""
    root = scratch("json", {"Shown.gd": "extends Node\n"})
    with FakeServer(lambda _uri: [diagnostic(1, "boom", 2, 0)]) as server:
        code, out, _err = run_cli([*judge_cli(root, server.port, "Shown.gd"), "--json"])
    payload = json.loads(out)
    check("the failing verdict survives the JSON", code == 1, f"{code} {out!r}")
    check("one failure is counted", payload.get("failures") == 1, out)
    check("no file is unanswered", payload.get("unanswered") == [], out)
    check(
        "the diagnostics are carried through",
        payload["files"][0]["diagnostics"][0]["message"] == "boom",
        out,
    )


def case_changed_files() -> None:
    """The default target is what the working tree touched, tracked and untracked alike."""
    root = scratch("repo", {"Tracked.gd": "extends Node\n", "Notes.md": "change me\n"})
    git(root, "init")
    git(root, "add", ".")
    commit(root, "seed")
    (root / "Tracked.gd").write_text("extends Node\n\n\n# edited\n", encoding="utf-8")
    (root / "Untracked.gd").write_text("extends Node\n", encoding="utf-8")
    (root / "Notes.md").write_text("changed\n", encoding="utf-8")
    names = sorted(path.name for path in lsp.changed_gd_files(root))
    check(
        "a tracked edit and an untracked file are both listed",
        names == ["Tracked.gd", "Untracked.gd"],
        str(names),
    )
    check("a non-.gd edit is not judged", "Notes.md" not in names, str(names))

    # A deleted file is in `git diff` and on no disk, so asking a server about it would be a
    # question about a file that is not there.
    (root / "Dying.gd").write_text("extends Node\n", encoding="utf-8")
    git(root, "add", "Dying.gd")
    commit(root, "add a file about to be deleted")
    (root / "Dying.gd").unlink()
    names = sorted(path.name for path in lsp.changed_gd_files(root))
    check("a deleted .gd is not asked about", "Dying.gd" not in names, str(names))
    check(
        "the remaining edits are still found",
        names == ["Tracked.gd", "Untracked.gd"],
        str(names),
    )

    # A checkout with no commit yet has no HEAD to diff against, and is still a working tree.
    unborn = scratch("unborn", {"Fresh.gd": "extends Node\n"})
    git(unborn, "init")
    names = sorted(path.name for path in lsp.changed_gd_files(unborn))
    check("an unborn HEAD is not an error", names == ["Fresh.gd"], str(names))


def case_report() -> None:
    """The address is 1-based, like every other one in this repository."""
    root = scratch("report", {"Shown.gd": "extends Node\n"})
    target = (root / "Shown.gd").resolve()
    lines, failures = lsp.report({target: [diagnostic(1, "boom", 4, 17)]}, root)
    check("one failing diagnostic counted", failures == 1, str(failures))
    check("line and column are 1-based", lines[0].endswith(":5:18: error: boom"), lines[0])


def main() -> int:
    try:
        case_transport()
        case_uri_match()
        case_silence()
        case_severity()
        case_absence()
        case_stale_class_cache()
        case_stale_member_cache()
        case_bad_timeout()
        case_malformed_payload()
        case_duplicates()
        case_did_close()
        case_initialize_refused()
        case_json()
        case_changed_files()
        case_report()
        return finish()
    finally:
        # The scratch tree is removed even when a case raises: a suite that only cleans up on the
        # path where nothing went wrong leaves its litter behind exactly when someone is looking.
        shutil.rmtree(WORK, ignore_errors=True)


if __name__ == "__main__":
    raise SystemExit(main())
