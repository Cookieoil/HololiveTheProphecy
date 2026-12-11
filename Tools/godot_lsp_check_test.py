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
  * the absence - no server on the port is exit 2 naming the engine fallback, not a green tick.

A fake server on an ephemeral loopback port stands in for the editor, so the suite runs headless
and needs neither Godot nor an open project.
"""

from __future__ import annotations

import contextlib
import importlib.util
import io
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

    def __init__(self, publish, *, answer_uri=None, silent=False):
        super().__init__(daemon=True)
        self.publish = publish
        self.answer_uri = answer_uri
        self.silent = silent
        self.answered_request: list[object] = []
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
                    if method == "initialize":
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
        code, out, err = run_cli(
            ["Broken.gd", "--root", str(root), "--port", str(server.port), "--timeout", "6"]
        )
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
        code, out, err = run_cli(
            ["Quiet.gd", "--root", str(root), "--port", str(server.port), "--timeout", "2"]
        )
    check("a silent server is exit 2", code == 2, f"{code} {out!r} {err!r}")
    check("the unanswered file is named", "no diagnostics published for" in err, err)
    check("nothing was reported as clean", "clean" not in out, out)


def case_severity() -> None:
    """Warnings are errors in `project.godot`; hints change nothing."""
    root = scratch("severity", {"Mixed.gd": "extends Node\n"})
    published = [diagnostic(2, "declared but never used"), diagnostic(4, "could be const")]
    with FakeServer(lambda _uri: published) as server:
        code, out, _err = run_cli(
            ["Mixed.gd", "--root", str(root), "--port", str(server.port), "--timeout", "6"]
        )
    check("severity 2 fails the run", code == 1, f"{code} {out!r}")
    check("the warning is printed", "warning: declared but never used" in out, out)
    check("a hint does not reach the report", "could be const" not in out, out)
    check("an unlabelled diagnostic defaults to failing", lsp.severity_of({}) == 1)


def case_absence() -> None:
    """No server on the port is a refusal that names the way out."""
    root = scratch("absent", {"Alone.gd": "extends Node\n", "Notes.md": "x\n"})
    code, _out, err = run_cli(
        ["Alone.gd", "--root", str(root), "--port", str(refused_port()), "--timeout", "2"]
    )
    check("a closed port is exit 2", code == 2, f"{code} {err!r}")
    check("the engine fallback is named", "quick_check.ps1 -Compile" in err, err)
    code, out, err = run_cli(["Notes.md", "--root", str(root), "--port", str(refused_port())])
    check(
        "a file the server cannot index is refused, not passed",
        code == 2 and "not a .gd file" in err and "clean" not in out,
        f"{code} {out!r} {err!r}",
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


def case_report() -> None:
    """The address is 1-based, like every other one in this repository."""
    root = scratch("report", {"Shown.gd": "extends Node\n"})
    target = (root / "Shown.gd").resolve()
    lines, failures = lsp.report({target: [diagnostic(1, "boom", 4, 17)]}, root)
    check("one failing diagnostic counted", failures == 1, str(failures))
    check("line and column are 1-based", lines[0].endswith(":5:18: error: boom"), lines[0])


def main() -> int:
    case_transport()
    case_uri_match()
    case_silence()
    case_severity()
    case_absence()
    case_changed_files()
    case_report()
    code = finish()
    shutil.rmtree(WORK, ignore_errors=True)
    return code


if __name__ == "__main__":
    raise SystemExit(main())
