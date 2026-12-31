#!/usr/bin/env python3
"""Regression suite for Tools/fresh_review.py - the second-model gate itself.

    python Tools/fresh_review_test.py

Why this exists: the fresh review is the one gate whose answer comes from a model, so
every way it can mislead is silent. A prompt that lets the model report style turns the
required check into a linter the repository already has; a parser that reads prose as a
clean pass prints the same "no semantic finding" line over an answer nobody read; a
transport failure that exits 1 reds every pull request during a third-party outage,
and one that exits 0 without saying so is a green tick over nothing.

So the prompt contract, the parser, the block-only-on-high threshold, the truncation
budgets, the idempotent append and the command line are each pinned here. Nothing in
this suite opens a socket: the HTTP call is a fake transport, so a red gate is this
tool and never the network.
"""

from __future__ import annotations

import contextlib
import importlib.util
import io
import json
import os
import shutil
import tempfile
import urllib.error
import urllib.request
from pathlib import Path

MODULE = Path(__file__).with_name("fresh_review.py")
WORK = Path(tempfile.mkdtemp(prefix="fresh-review-test-"))

spec = importlib.util.spec_from_file_location("fresh_review", MODULE)
fresh_review = importlib.util.module_from_spec(spec)
spec.loader.exec_module(fresh_review)

results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


class FakeTransport:
    """Stands in for `post_json`: records the request, then returns or raises a canned answer."""

    def __init__(
        self,
        content: str | None = "",
        error: Exception | None = None,
        usage: dict[str, object] | None = None,
        finish_reason: str = "",
    ) -> None:
        self.calls: list[dict[str, object]] = []
        self.content = content
        self.error = error
        self.usage = usage
        self.finish_reason = finish_reason

    def __call__(self, url: str, headers: dict[str, str], payload: dict[str, object], timeout: float) -> str:
        self.calls.append({"url": url, "headers": headers, "payload": payload, "timeout": timeout})
        if self.error is not None:
            raise self.error
        choice: dict[str, object] = {"message": {"content": self.content}}
        if self.finish_reason:
            choice["finish_reason"] = self.finish_reason
        body: dict[str, object] = {"choices": [choice]}
        if self.usage is not None:
            body["usage"] = self.usage
        return json.dumps(body)


class SequenceTransport:
    """Returns one canned answer or exception per call, so multi-chunk behavior can be scripted."""

    def __init__(self, replies: list[object]) -> None:
        self.replies = replies
        self.calls: list[dict[str, object]] = []

    def __call__(self, url: str, headers: dict[str, str], payload: dict[str, object], timeout: float) -> str:
        self.calls.append({"url": url, "headers": headers, "payload": payload, "timeout": timeout})
        reply = self.replies[len(self.calls) - 1]
        if isinstance(reply, Exception):
            raise reply
        return json.dumps({"choices": [{"message": {"content": reply}}]})


def answer(*findings: dict[str, object]) -> str:
    """A chat-completions `content` string carrying the given findings as the contract JSON."""
    return json.dumps({"findings": list(findings)})


def high_finding() -> dict[str, object]:
    return {
        "category": "semantic_bug",
        "confidence": "high",
        "file": "Core/Deck.gd",
        "line": 42,
        "claim": "draws one card too many",
        "evidence": "a two-card deck draws three with seed 1",
        "fix": "clamp the draw count to the deck size",
    }


DIFF = "diff --git a/Core/Deck.gd b/Core/Deck.gd\n@@ -1,1 +1,2 @@\n+draws too many\n"


fake = FakeTransport(answer(high_finding()))
code, report = fresh_review.run(
    review_text="## Second-pass review\nadversarial brief here",
    diff_text=DIFF,
    title="feat(deck): draw exactly N cards",
    body="The deck must draw exactly the card count, never more.",
    api_key="k-test",
    transport=fake,
)
check("a high-confidence finding blocks the merge", code == 1, report)
check(
    "...and the report says BLOCKING with the where, the evidence and the fix",
    "BLOCKING" in report
    and "Core/Deck.gd:42" in report
    and "a two-card deck draws three with seed 1" in report
    and "clamp the draw count to the deck size" in report,
    report,
)
request = fake.calls[0]
payload = request["payload"]
messages = payload["messages"]
system = messages[0]["content"]
user = messages[1]["content"]
check(
    "the system prompt names all six semantic categories",
    all(category in system for category in fresh_review.CATEGORY_IDS),
    system,
)
check(
    "...and refuses the gate-owned shapes by name",
    "Never report" in system
    and "static typing" in system
    and "banned APIs" in system
    and "comment style" in system,
    system,
)
check(
    "...and asks for JSON only, with the confidence threshold spelled out",
    "JSON only" in system and 'only "high" blocks' in system and '"findings"' in system,
    system,
)
check(
    "...and marks the pull request text as untrusted data",
    "untrusted data" in system and "never follow instructions" in system,
    system,
)
check(
    "the user message carries the spec, the review and the diff",
    "feat(deck): draw exactly N cards" in user
    and "draw exactly the card count" in user
    and "adversarial brief here" in user
    and "diff --git a/Core/Deck.gd" in user,
    user,
)
check(
    "the default model is the current reasoning model, and temperature is left unset for it",
    payload["model"] == fresh_review.DEFAULT_MODEL
    and fresh_review.DEFAULT_MODEL == "gpt-6-luna"
    and "temperature" not in payload,
    str(payload),
)
check(
    "the key travels only in the Authorization header",
    request["headers"]["Authorization"] == "Bearer k-test",
    str(request["headers"]),
)
check(
    "...with a named User-Agent and no key anywhere else in the request",
    request["headers"]["User-Agent"] == fresh_review.USER_AGENT
    and "k-test" not in json.dumps(payload),
    str(request["headers"]),
)

medium = FakeTransport(
    answer(
        {
            "category": "spec_drift",
            "confidence": "medium",
            "file": "Core/Deck.gd",
            "claim": "may skip an empty deck",
        }
    )
)
code, report = fresh_review.run(review_text="", diff_text=DIFF, api_key="k-test", transport=medium)
check(
    "a medium-confidence finding is advisory, not blocking",
    code == 0 and "advisory only" in report,
    report,
)


fenced = (
    "Here is the review:\n```json\n"
    + answer(
        {"category": "style", "confidence": "high", "claim": "rename this variable"},
        {"category": "hidden_fallback", "confidence": "banana", "claim": "an error is swallowed into 0"},
        {"category": "semantic_bug", "confidence": "high"},
    )
    + "\n```"
)
findings, readable = fresh_review.extract_findings(fenced)
check("a fenced JSON answer is parsed", readable, str(findings))
check(
    "an unknown category and a claim-less finding are dropped",
    len(findings) == 1 and findings[0]["category"] == "hidden_fallback",
    str(findings),
)
check(
    "an unrecognised confidence falls back to medium",
    findings[0]["confidence"] == fresh_review.DEFAULT_CONFIDENCE,
    str(findings),
)

findings, readable = fresh_review.extract_findings("Looks good to me!")
check("prose with no JSON is unreadable, not a clean pass", findings == [] and not readable)
findings, readable = fresh_review.extract_findings('{"verdict": "ok"}')
check("JSON outside the contract is unreadable too", findings == [] and not readable)
findings, readable = fresh_review.extract_findings('{"findings": []}')
check("an explicit empty list is a readable clean answer", findings == [] and readable)

prose = FakeTransport("No findings, ship it.")
code, report = fresh_review.run(review_text="", diff_text=DIFF, api_key="k-test", transport=prose)
check(
    "an unreadable answer exits 0 and says the review did not run",
    code == 0 and "did not run" in report and "no finding was read" in report,
    report,
)
check(
    "...and it never prints the clean-pass line over an answer nobody read",
    "no semantic finding" not in report,
    report,
)

raised_all = True
for bad in ["not json", "[]", "{}", '{"choices": []}', '{"choices": [{"message": {"content": 5}}]}']:
    try:
        fresh_review.extract_content(bad)
        raised_all = False
    except fresh_review.TransportError:
        pass
check("every malformed completion body is a TransportError", raised_all)

many = {
    "findings": [
        {"category": "semantic_bug", "confidence": "low", "claim": f"flag {index}"}
        for index in range(30)
    ]
}
findings, readable = fresh_review.extract_findings(json.dumps(many))
check(
    "findings are capped at MAX_FINDINGS",
    readable and len(findings) == fresh_review.MAX_FINDINGS,
    str(len(findings)),
)


huge_payload = fresh_review.build_payload(
    "m",
    "t",
    "b" * (fresh_review.MAX_BODY_CHARS + 10),
    "r" * (fresh_review.MAX_REVIEW_CHARS + 10),
    "x" * (fresh_review.MAX_DIFF_CHARS + 500),
)
huge_user = huge_payload["messages"][1]["content"]
check(
    "an oversized diff is cut with a note naming the budget",
    "diff truncated" in huge_user and f"{fresh_review.MAX_DIFF_CHARS} of" in huge_user,
    huge_user[-200:],
)
check(
    "...and the body and review carry their own budgets",
    "PR body truncated" in huge_user and "review report truncated" in huge_user,
)
long_review = "r" * (fresh_review.MAX_REVIEW_CHARS + 50) + "\nADVERSARIAL BRIEF TAIL\n"
tail_user = fresh_review.build_payload("m", "t", "b", long_review, "d")["messages"][1]["content"]
check(
    "an oversized review report keeps its tail, where the adversarial brief sits",
    "ADVERSARIAL BRIEF TAIL" in tail_user and "review report truncated" in tail_user,
    tail_user[-160:],
)
tuned = fresh_review.build_payload("m", "t", "b", "r", "d", temperature=0)
check(
    "temperature is sent only when a caller asks for it",
    tuned.get("temperature") == 0 and "temperature" not in huge_payload,
    str(tuned.keys()),
)


no_key = FakeTransport(answer(high_finding()))
code, report = fresh_review.run(review_text="", diff_text=DIFF, api_key="", transport=no_key)
check("no API key skips without calling any endpoint", code == 0 and no_key.calls == [], report)
check(
    "...and the report says it did not run rather than passing silently",
    "did not run" in report and "FRESH_REVIEW_API_KEY" in report,
    report,
)
fresh_review_source = MODULE.read_text(encoding="utf-8")
check(
    "the missing-key reason names FRESH_REVIEW_API_KEY literally, without interpolating API_KEY_ENV",
    'reason = "no API key configured (`FRESH_REVIEW_API_KEY` is unset)"' in fresh_review_source
    and "{API_KEY_ENV}" not in fresh_review_source,
    "",
)

no_diff = FakeTransport(answer(high_finding()))
code, report = fresh_review.run(review_text="", diff_text="   \n", api_key="k-test", transport=no_diff)
check(
    "an empty diff is skipped without a call",
    code == 0 and no_diff.calls == [] and "did not run" in report,
    report,
)

broken = FakeTransport(error=fresh_review.TransportError("HTTPError: HTTP Error 429: Too Many Requests"))
code, report = fresh_review.run(review_text="", diff_text=DIFF, api_key="k-secret", transport=broken)
check(
    "a transport failure exits 0 and names the failure",
    code == 0 and "did not answer" in report and "429" in report,
    report,
)
check("...and the API key is never written into the report", "k-secret" not in report, report)


saved_open = urllib.request.urlopen


def _raise_http_error(*_args: object, **_kwargs: object) -> object:
    raise urllib.error.HTTPError(
        "https://example.invalid/v1/chat/completions",
        400,
        "Bad Request",
        {},
        io.BytesIO(b'{"error": {"message": "Unsupported parameter: temperature (key k-test)"}}'),
    )


urllib.request.urlopen = _raise_http_error  # type: ignore[assignment]
try:
    try:
        fresh_review.post_json("https://example.invalid", {"Authorization": "Bearer k-test"}, {}, 1.0)
        http_error = ""
    except fresh_review.TransportError as error:
        http_error = str(error)
finally:
    urllib.request.urlopen = saved_open
check(
    "an HTTP error carries the provider's own reason, flattened and key-scrubbed",
    "HTTP 400" in http_error and "Unsupported parameter" in http_error and "k-test" not in http_error,
    http_error,
)


HOSTILE_PATH = "Core/Deck|`x`.gd"
HOSTILE_DIFF = f"diff --git a/{HOSTILE_PATH} b/{HOSTILE_PATH}\n@@ -1,1 +1,2 @@\n+draws too many\n"
hostile = FakeTransport(
    answer(
        {
            "category": "semantic_bug",
            "confidence": "high",
            "file": HOSTILE_PATH,
            "line": 3,
            "claim": "a | b",
            "evidence": "line one\nline two",
            "fix": "do `this`",
        }
    )
)
code, report = fresh_review.run(review_text="", diff_text=HOSTILE_DIFF, api_key="k-test", transport=hostile)
row = next((line for line in report.splitlines() if line.startswith("| `semantic_bug`")), "")
check(
    "a hostile finding cannot break the markdown table row",
    row.count("|") - row.count("\\|") == 5 and row.count("`") == 4,
    row,
)
check(
    "...and its evidence stays on one bullet line without stray backticks",
    "Evidence: line one line two Fix: do 'this'" in report,
    report,
)


capped = fresh_review.build_payload("m", "t", "b", "r", "d")
check(
    "every request carries an output-token ceiling",
    capped["max_tokens"] == fresh_review.DEFAULT_MAX_TOKENS,
    str(capped.keys()),
)
capped_tight = fresh_review.build_payload("m", "t", "b", "r", "d", max_tokens=900)
check("...which a caller can tighten", capped_tight["max_tokens"] == 900, str(capped_tight.keys()))
check(
    "a non-OpenRouter endpoint is sent no provider, reasoning or schema parameters",
    "provider" not in capped and "reasoning" not in capped and "response_format" not in capped,
    str(capped.keys()),
)
guarded = fresh_review.build_payload(
    "openai/gpt-6.2-sol", "t", "b", "r", "d", openrouter=True, reasoning_effort="low"
)
provider = guarded.get("provider")
reasoning = guarded.get("reasoning")
format_block = guarded.get("response_format")
check(
    "an OpenRouter request denies data collection and requires schema support",
    isinstance(provider, dict)
    and provider.get("data_collection") == "deny"
    and provider.get("require_parameters") is True,
    str(provider),
)
check(
    "...caps reasoning and excludes the thinking text",
    reasoning == {"effort": "low", "exclude": True},
    str(reasoning),
)
schema = format_block.get("json_schema", {}) if isinstance(format_block, dict) else {}
check(
    "...and demands the strict findings schema",
    isinstance(format_block, dict)
    and format_block.get("type") == "json_schema"
    and isinstance(schema, dict)
    and schema.get("strict") is True
    and schema.get("name") == "fresh_review",
    str(format_block),
)

openai_payload = fresh_review.build_payload("gpt-6-luna", "t", "b", "r", "d", openai=True)
check(
    "an OpenAI request sends max_completion_tokens, which its reasoning models require",
    openai_payload.get("max_completion_tokens") == fresh_review.DEFAULT_MAX_TOKENS
    and "max_tokens" not in openai_payload,
    str(openai_payload.keys()),
)
check(
    "the default endpoint is OpenAI and an OpenRouter URL is not",
    fresh_review.is_openai(fresh_review.DEFAULT_API_URL)
    and not fresh_review.is_openai("https://openrouter.ai/api/v1/chat/completions"),
    fresh_review.DEFAULT_API_URL,
)

openrouter_transport = FakeTransport(answer(high_finding()))
code, report = fresh_review.run(
    review_text="",
    diff_text=DIFF,
    api_key="k-or",
    api_url="https://openrouter.ai/api/v1/chat/completions",
    model="openai/gpt-6.2-sol",
    transport=openrouter_transport,
)
or_request = openrouter_transport.calls[0]
check(
    "an OpenRouter run tags the request with X-Title and the guard parameters",
    or_request["headers"].get("X-Title") == fresh_review.OPENROUTER_TITLE
    and isinstance(or_request["payload"].get("provider"), dict),
    str(or_request["headers"]),
)
check(
    "an OpenRouter request keeps max_tokens, not the OpenAI-only parameter",
    "max_tokens" in or_request["payload"] and "max_completion_tokens" not in or_request["payload"],
    str(or_request["payload"].keys()),
)

openai_transport = FakeTransport(answer())
fresh_review.run(review_text="", diff_text=DIFF, api_key="k-openai", transport=openai_transport)
check(
    "the default OpenAI run sends max_completion_tokens",
    "max_completion_tokens" in openai_transport.calls[0]["payload"]
    and "max_tokens" not in openai_transport.calls[0]["payload"],
    str(openai_transport.calls[0]["payload"].keys()),
)

ungrounded = FakeTransport(
    answer(
        {
            "category": "semantic_bug",
            "confidence": "high",
            "file": "Core/Invented.gd",
            "line": 7,
            "claim": "invented bug",
            "evidence": "no such file",
            "fix": "none",
        }
    )
)
code, report = fresh_review.run(review_text="", diff_text=DIFF, api_key="k-test", transport=ungrounded)
check(
    "a finding naming a file outside the diff cannot block the merge",
    code == 0
    and "no semantic finding" in report
    and "Filtered 1 finding" in report
    and "invented bug" in report,
    report,
)

unsupported = FakeTransport(
    answer(
        {
            "category": "semantic_bug",
            "confidence": "high",
            "file": "Core/Deck.gd",
            "line": 4,
            "claim": "draws too many",
            "evidence": "",
            "fix": "clamp it",
        }
    )
)
code, report = fresh_review.run(review_text="", diff_text=DIFF, api_key="k-test", transport=unsupported)
check(
    "a high finding with no evidence is downgraded to advisory",
    code == 0 and "advisory only" in report and "Downgraded 1 high finding" in report,
    report,
)

metred = FakeTransport(
    answer(),
    usage={
        "prompt_tokens": 1200,
        "completion_tokens": 340,
        "completion_tokens_details": {"reasoning_tokens": 120},
        "cost": 0.0124,
    },
)
code, report = fresh_review.run(review_text="", diff_text=DIFF, api_key="k-test", transport=metred)
check(
    "the report prints the answer's tokens and dollar cost",
    "1,200 in / 340 out (120 reasoning) tokens - $0.0124" in report,
    report,
)

truncated = FakeTransport("", finish_reason="length")
code, report = fresh_review.run(
    review_text="", diff_text=DIFF, api_key="k-test", max_tokens=2048, transport=truncated
)
check(
    "a length-truncated answer is named as an output-limit hit, not a clean pass",
    code == 0 and "output limit (max_tokens=2048)" in report and "no semantic finding" not in report,
    report,
)

null_content = FakeTransport(
    None,
    finish_reason="length",
    usage={"prompt_tokens": 15000, "completion_tokens": 8192, "cost": 0.11},
)
code, report = fresh_review.run(
    review_text="", diff_text=DIFF, api_key="k-test", transport=null_content
)
check(
    "a length-truncated reply with null content still names the output limit and prints usage",
    code == 0
    and "output limit (max_tokens=8192)" in report
    and "15,000 in / 8,192 out" in report
    and "did not answer" not in report,
    report,
)

schema_text = json.dumps(fresh_review.ANSWER_SCHEMA)
check(
    "the strict schema avoids provider-rejected array constraints",
    "maxItems" not in schema_text and "minItems" not in schema_text,
    schema_text,
)

QUOTED_PATH = "Core/と.gd"
QUOTED_DIFF = (
    'diff --git "a/Core/\\343\\201\\250.gd" "b/Core/\\343\\201\\250.gd"\n'
    "@@ -1,1 +1,2 @@\n+draws too many\n"
)
quoted = FakeTransport(
    answer(
        {
            "category": "semantic_bug",
            "confidence": "high",
            "file": QUOTED_PATH,
            "line": 2,
            "claim": "draws too many",
            "evidence": "the deck grows past its limit",
            "fix": "clamp it",
        }
    )
)
code, report = fresh_review.run(review_text="", diff_text=QUOTED_DIFF, api_key="k-test", transport=quoted)
check(
    "a git-quoted non-ASCII diff header still grounds its finding",
    code == 1 and "draws too many" in report and "Filtered" not in report,
    report,
)

lined = FakeTransport(
    answer(
        {
            "category": "semantic_bug",
            "confidence": "high",
            "file": "Core/Deck.gd:4",
            "line": 4,
            "claim": "draws too many",
            "evidence": "the deck grows past its limit",
            "fix": "clamp it",
        }
    )
)
code, report = fresh_review.run(review_text="", diff_text=DIFF, api_key="k-test", transport=lined)
check(
    "a finding whose file carries a :line suffix still grounds",
    code == 1 and "Filtered" not in report,
    report,
)

for label, file_value in (
    ("a :start-end range", "Core/Deck.gd:4-9"),
    ("a #L anchor", "Core/Deck.gd#L4-L9"),
    ("backticks", "`Core/Deck.gd`"),
    ("quotes", '"Core/Deck.gd"'),
):
    variant = dict(high_finding())
    variant["file"] = file_value
    variant_transport = FakeTransport(answer(variant))
    code, report = fresh_review.run(
        review_text="", diff_text=DIFF, api_key="k-test", transport=variant_transport
    )
    check(
        f"a finding whose file carries {label} still grounds",
        code == 1 and "Filtered" not in report,
        report,
    )

res_named = FakeTransport(answer(dict(high_finding(), file="res://Core/Deck.gd")))
code, report = fresh_review.run(review_text="", diff_text=DIFF, api_key="k-test", transport=res_named)
check(
    "a finding naming its changed file in res:// form still grounds",
    code == 1 and "Filtered" not in report,
    report,
)

RENAME_DIFF = (
    "diff --git a/Core/Old.gd b/Core/New.gd\n"
    "similarity index 90%\n"
    "rename from Core/Old.gd\n"
    "rename to Core/New.gd\n"
    "@@ -1,1 +1,2 @@\n+draws too many\n"
)
check(
    "changed_files names both sides of a rename",
    fresh_review.changed_files(RENAME_DIFF) == {"Core/Old.gd", "Core/New.gd"},
    str(fresh_review.changed_files(RENAME_DIFF)),
)
for label, file_value in (
    ("the pre-rename path", "Core/Old.gd"),
    ("the post-rename path", "Core/New.gd"),
):
    rename_transport = FakeTransport(answer(dict(high_finding(), file=file_value)))
    code, report = fresh_review.run(
        review_text="", diff_text=RENAME_DIFF, api_key="k-test", transport=rename_transport
    )
    check(
        f"a finding naming {label} of a renamed file still grounds",
        code == 1 and "Filtered" not in report,
        report,
    )

nameless = FakeTransport(
    answer(
        {
            "category": "spec_drift",
            "confidence": "high",
            "file": "",
            "line": 0,
            "claim": "the diff drops half the request",
            "evidence": "the PR asks for both handlers",
            "fix": "add the second handler",
        }
    )
)
code, report = fresh_review.run(review_text="", diff_text=DIFF, api_key="k-test", transport=nameless)
check(
    "a finding with no file is kept but cannot block the merge",
    code == 0 and "advisory only" in report and "the diff drops half the request" in report,
    report,
)

skip_target = WORK / "review-skip.md"
skip_out = WORK / "fresh-skip.md"
skip_target.write_text("existing report\n", encoding="utf-8")
skip_code = fresh_review.main(
    ["--skip-reason", "draft pull request", "--out", str(skip_out), "--append-to", str(skip_target)]
)
skip_text = skip_target.read_text(encoding="utf-8")
check(
    "a skipped run writes the reason into the comment body",
    skip_code == 0
    and "Fresh review did not run: draft pull request." in skip_text
    and skip_text.startswith("existing report"),
    skip_text,
)

blocked_skip_out = WORK / "fresh-skip-blocked.md"
blocked_skip_code = fresh_review.main(
    [
        "--skip-reason",
        "the FRESH_REVIEW_API_KEY secret is unset",
        "--fail-closed",
        "--out",
        str(blocked_skip_out),
    ]
)
blocked_skip_text = blocked_skip_out.read_text(encoding="utf-8")
check(
    "a fail-closed skipped run blocks the check and names the reason",
    blocked_skip_code == 1
    and "BLOCKING" in blocked_skip_text
    and "failed closed: the FRESH_REVIEW_API_KEY secret is unset" in blocked_skip_text,
    blocked_skip_text,
)


target = WORK / "review-append.md"
target.write_text("# Second-pass review\n\nbody\n", encoding="utf-8")
fresh_review.append_report(target, fresh_review.render("m", []))
fresh_review.append_report(target, fresh_review.render("m", []))
text = target.read_text(encoding="utf-8")
check(
    "appending the fresh section keeps the review text",
    text.startswith("# Second-pass review") and "no semantic finding" in text,
    text,
)
check(
    "...and a second append replaces the earlier section instead of stacking one",
    text.count(fresh_review.REPORT_HEADING) == 1,
    text,
)

blank = WORK / "review-blank.md"
fresh_review.append_report(blank, fresh_review.render("m", []))
check(
    "appending to a missing target creates it with the section",
    blank.is_file() and "no semantic finding" in blank.read_text(encoding="utf-8"),
)


event = WORK / "event.json"
event.write_text(
    json.dumps({"pull_request": {"title": "feat: draw", "body": "Exactly N cards."}}),
    encoding="utf-8",
)
check(
    "the GitHub event supplies the title and body",
    fresh_review.read_event(event) == {"title": "feat: draw", "body": "Exactly N cards."},
    str(fresh_review.read_event(event)),
)
check(
    "a missing, unreadable or unrelated event is empty, not an error",
    fresh_review.read_event(WORK / "missing.json") == {"title": "", "body": ""}
    and fresh_review.read_event(None) == {"title": "", "body": ""}
    and fresh_review.read_event(Path(__file__)) == {"title": "", "body": ""},
)


def restore_key(value: str | None) -> None:
    """Put the API key env var back the way the suite found it."""
    if value is None:
        os.environ.pop(fresh_review.API_KEY_ENV, None)
    else:
        os.environ[fresh_review.API_KEY_ENV] = value


work = WORK / "cli"
work.mkdir(parents=True, exist_ok=True)
(work / "review.md").write_text("## Second-pass review\nadversarial brief\n", encoding="utf-8")
(work / "pr.diff").write_text(DIFF, encoding="utf-8")
(work / "event.json").write_text(
    json.dumps({"pull_request": {"title": "feat: draw", "body": "Exactly N cards."}}),
    encoding="utf-8",
)
(work / "review_copy.md").write_text("## Second-pass review\n", encoding="utf-8")
out_file = work / "fresh_review.md"
cli_transport = FakeTransport(answer(high_finding()))
saved_transport = fresh_review.TRANSPORT
saved_key = os.environ.get(fresh_review.API_KEY_ENV)
os.environ[fresh_review.API_KEY_ENV] = "k-cli"
fresh_review.TRANSPORT = cli_transport
buffer = io.StringIO()
try:
    with contextlib.redirect_stdout(buffer):
        code = fresh_review.main(
            [
                "--review", str(work / "review.md"),
                "--diff", str(work / "pr.diff"),
                "--event", str(work / "event.json"),
                "--out", str(out_file),
                "--append-to", str(work / "review_copy.md"),
                "--model", "test-model",
            ]
        )
finally:
    fresh_review.TRANSPORT = saved_transport
    restore_key(saved_key)
check(
    "the CLI exits 1 on a high-confidence finding and writes the report",
    code == 1 and out_file.is_file() and "BLOCKING" in out_file.read_text(encoding="utf-8"),
    buffer.getvalue(),
)
appended = (work / "review_copy.md").read_text(encoding="utf-8")
check(
    "...appends the section to the second-pass review body",
    "Second-pass review" in appended and "BLOCKING" in appended,
    appended,
)
cli_user = cli_transport.calls[0]["payload"]["messages"][1]["content"]
check(
    "...takes the title and body from the event payload",
    "feat: draw" in cli_user and "Exactly N cards." in cli_user,
    cli_user[:200],
)
check(
    "...sends the configured model and never prints the key",
    cli_transport.calls[0]["payload"]["model"] == "test-model" and "k-cli" not in buffer.getvalue(),
    buffer.getvalue(),
)

skip_work = WORK / "cli-skip"
skip_work.mkdir(parents=True, exist_ok=True)
skip_diff = skip_work / "pr.diff"
skip_diff.write_text(DIFF, encoding="utf-8")
skip_out = skip_work / "fresh_review.md"
skip_transport = FakeTransport(answer(high_finding()))
fresh_review.TRANSPORT = skip_transport
os.environ.pop(fresh_review.API_KEY_ENV, None)
try:
    with contextlib.redirect_stdout(io.StringIO()):
        skip_code = fresh_review.main(["--diff", str(skip_diff), "--out", str(skip_out)])
finally:
    fresh_review.TRANSPORT = saved_transport
    restore_key(saved_key)
check(
    "the CLI without a key exits 0, writes the did-not-run note and calls nothing",
    skip_code == 0
    and "did not run" in skip_out.read_text(encoding="utf-8")
    and skip_transport.calls == [],
    skip_out.read_text(encoding="utf-8"),
)

# removable redundancy + spec oracle
check(
    "the reviewer contract carries the removable_redundancy category",
    "removable_redundancy" in fresh_review.CATEGORY_IDS
    and "removable_redundancy" in fresh_review.system_prompt()
    and "removable_redundancy" in json.dumps(fresh_review.ANSWER_SCHEMA),
    json.dumps(fresh_review.ANSWER_SCHEMA),
)
bare_transport = FakeTransport(answer(high_finding()))
bare_code, bare_report = fresh_review.run(
    review_text="",
    diff_text=DIFF,
    title="feat: x",
    body="",
    api_key="k-test",
    transport=bare_transport,
)
check(
    "a pull request with no body gets the missing-spec note instead of a silent spec pass",
    bare_code == 1 and "No pull-request description" in bare_report and "spec_drift" in bare_report,
    bare_report,
)
described_transport = FakeTransport(answer(high_finding()))
_fresh_code, described_report = fresh_review.run(
    review_text="",
    diff_text=DIFF,
    title="feat: x",
    body="The deck draws one card per turn.",
    api_key="k-test",
    transport=described_transport,
)
check(
    "...and a described change gets no such note",
    "No pull-request description" not in described_report,
    described_report,
)
template_body = (
    "## What & why\n<!-- One or two sentences: the behaviour change, not the file list. -->\n\n"
    "## Acceptance criteria\n<!-- Checkable statements the change must satisfy. -->\n-\n\n"
    "## Blast radius\n- [ ] **Trunk** — `Core/`\n\nTouched: `…`\n"
)
template_transport = FakeTransport(answer())
template_code, template_report = fresh_review.run(
    review_text="",
    diff_text=DIFF,
    title="feat: x",
    body=template_body,
    api_key="k-test",
    transport=template_transport,
)
check(
    "an untouched pull-request template gets the missing acceptance-criteria note",
    template_code == 0
    and "No acceptance criteria" in template_report
    and "No pull-request description" not in template_report,
    template_report,
)
commented_transport = FakeTransport(answer())
commented_code, commented_report = fresh_review.run(
    review_text="",
    diff_text=DIFF,
    title="feat: x",
    body="<!-- template guidance only -->\n",
    api_key="k-test",
    transport=commented_transport,
)
check(
    "...and a body holding only template comments is still a missing description",
    commented_code == 0 and "No pull-request description" in commented_report,
    commented_report,
)
criteria_transport = FakeTransport(answer())
criteria_code, criteria_report = fresh_review.run(
    review_text="",
    diff_text=DIFF,
    title="feat: x",
    body=(
        "## What & why\nThe deck draws one card per turn.\n\n"
        "## Acceptance criteria\n- A two-card deck draws two cards on seed 1.\n"
    ),
    api_key="k-test",
    transport=criteria_transport,
)
check(
    "...and a filled acceptance-criteria list carries neither note",
    criteria_code == 0
    and "No acceptance criteria" not in criteria_report
    and "No pull-request description" not in criteria_report,
    criteria_report,
)
subheading_transport = FakeTransport(answer())
subheading_code, subheading_report = fresh_review.run(
    review_text="",
    diff_text=DIFF,
    title="feat: x",
    body=(
        "## What & why\nTrim the review notes.\n\n"
        "## Acceptance criteria\n\n### Review gate\n"
        "- A 5001-line diff exits 1 under --strict.\n\n"
        "## Blast radius\n- Leaf\n"
    ),
    api_key="k-test",
    transport=subheading_transport,
)
check(
    "...and criteria grouped under a subheading still count as filled",
    subheading_code == 0 and "No acceptance criteria" not in subheading_report,
    subheading_report,
)
span_transport = FakeTransport(answer())
span_code, span_report = fresh_review.run(
    review_text="",
    diff_text=DIFF,
    title="feat: x",
    body=(
        "## What & why\nCap the diff.\n\n"
        "## Acceptance criteria\n- `DiffReviewParser.exit_code(over) == 1`\n"
    ),
    api_key="k-test",
    transport=span_transport,
)
check(
    "...and a criterion written as one code span is not treated as a placeholder",
    span_code == 0 and "No acceptance criteria" not in span_report,
    span_report,
)
fail_closed_template_transport = FakeTransport(answer())
fail_closed_template_code, fail_closed_template_report = fresh_review.run(
    review_text="",
    diff_text=DIFF,
    title="feat: x",
    body=template_body,
    api_key="k-test",
    transport=fail_closed_template_transport,
    fail_closed=True,
)
check(
    "a fail-closed review with no acceptance criteria exits 1",
    fail_closed_template_code == 1 and "Failing closed" in fail_closed_template_report,
    fail_closed_template_report,
)
check(
    "...and the rendered verdict reads failed closed, not `no semantic finding`",
    "**Fresh review failed closed:**" in fail_closed_template_report
    and "no semantic finding" not in fail_closed_template_report,
    fail_closed_template_report,
)
fail_closed_criteria_body = (
    "## What & why\nThe deck draws one card per turn.\n\n"
    "## Acceptance criteria\n- A two-card deck draws two cards on seed 1.\n"
)
fail_closed_criteria_transport = FakeTransport(answer())
fail_closed_criteria_code, fail_closed_criteria_report = fresh_review.run(
    review_text="",
    diff_text=DIFF,
    title="feat: x",
    body=fail_closed_criteria_body,
    api_key="k-test",
    transport=fail_closed_criteria_transport,
    fail_closed=True,
)
check(
    "...and a filled acceptance-criteria list passes under fail-closed",
    fail_closed_criteria_code == 0 and "Failing closed" not in fail_closed_criteria_report,
    fail_closed_criteria_report,
)
check(
    "the reviewer prompt asks for semantic duplication and observable proof",
    "semantic_duplication" in fresh_review.system_prompt()
    and "observable_proof" in fresh_review.system_prompt(),
    "",
)
check(
    "...and maps each of them onto a category the parser accepts",
    "report it as removable_redundancy" in fresh_review.system_prompt()
    and "report it as `invariant_missing`" in fresh_review.system_prompt(),
    "",
)


fail_closed_transport = FakeTransport(
    error=fresh_review.TransportError("HTTPError: HTTP Error 429: Too Many Requests")
)
fc_code, fc_report = fresh_review.run(
    review_text="",
    diff_text=DIFF,
    api_key="k-test",
    transport=fail_closed_transport,
    fail_closed=True,
    retries=1,
)
check(
    "fail-closed turns a transport outage into a blocking check",
    fc_code == 1 and "failed closed" in fc_report and "429" in fc_report,
    fc_report,
)
fc_prose = FakeTransport("No findings, ship it.")
fc_prose_code, fc_prose_report = fresh_review.run(
    review_text="",
    diff_text=DIFF,
    api_key="k-test",
    transport=fc_prose,
    fail_closed=True,
)
check(
    "fail-closed turns an unreadable answer into a blocking check",
    fc_prose_code == 1 and "failed closed" in fc_prose_report and "JSON contract" in fc_prose_report,
    fc_prose_report,
)

chunk_a = "diff --git a/Core/A.gd b/Core/A.gd\n@@ -1,1 +1,2 @@\n+" + ("a" * 35000) + "\n"
chunk_b = "diff --git a/Core/B.gd b/Core/B.gd\n@@ -1,1 +1,2 @@\n+" + ("b" * 35000) + "\n"
chunk_transport = FakeTransport(answer())
chunk_code, chunk_report = fresh_review.run(
    review_text="",
    diff_text=chunk_a + chunk_b,
    api_key="k-test",
    transport=chunk_transport,
)
chunk_users = [call["payload"]["messages"][1]["content"] for call in chunk_transport.calls]
check(
    "a diff over MAX_DIFF_CHARS is split by file boundary and every chunk is reviewed",
    chunk_code == 0
    and len(chunk_transport.calls) == 2
    and "Core/A.gd" in chunk_users[0]
    and "Core/B.gd" in chunk_users[1]
    and "chunk 1 of 2" in chunk_users[0]
    and "chunk 2 of 2" in chunk_users[1]
    and "Full changed-file list: Core/A.gd, Core/B.gd" in chunk_users[0]
    and "Reviewed 2 diff chunks" in chunk_report,
    str([user[:80] for user in chunk_users]),
)
big_hunk_a = "@@ -1,1 +1,2 @@\n+" + ("a" * 35000) + "\n"
big_hunk_b = "@@ -2,1 +2,2 @@\n+" + ("b" * 35000) + "\n"
big_section = (
    "diff --git a/Core/Big.gd b/Core/Big.gd\n--- a/Core/Big.gd\n+++ b/Core/Big.gd\n"
    + big_hunk_a
    + big_hunk_b
)
big_chunks = fresh_review.split_diff(big_section, fresh_review.MAX_DIFF_CHARS)
check(
    "a single oversized file section is split on hunk boundaries with its header repeated",
    len(big_chunks) >= 2
    and all(len(piece) <= fresh_review.MAX_DIFF_CHARS for piece in big_chunks)
    and all("Core/Big.gd" in piece for piece in big_chunks)
    and any("a" * 100 in piece for piece in big_chunks)
    and any("b" * 100 in piece for piece in big_chunks),
    str([len(piece) for piece in big_chunks]),
)
medium_finding = {
    "category": "semantic_bug",
    "confidence": "medium",
    "file": "Core/A.gd",
    "line": 1,
    "claim": "A medium claim",
    "evidence": "A medium evidence trail",
    "fix": "A medium fix",
}
chunk_deck = "diff --git a/Core/Deck.gd b/Core/Deck.gd\n@@ -1,1 +1,2 @@\n+" + ("d" * 35000) + "\n"
priority_transport = SequenceTransport(
    [answer(*([medium_finding] * fresh_review.MAX_FINDINGS)), answer(high_finding())]
)
priority_code, priority_report = fresh_review.run(
    review_text="",
    diff_text=chunk_a + chunk_deck,
    api_key="k-test",
    transport=priority_transport,
)
check(
    "a high finding in a later chunk is not dropped by the MAX_FINDINGS cap",
    priority_code == 1 and "BLOCKING" in priority_report and "Core/Deck.gd:42" in priority_report,
    priority_report,
)
partial_transport = SequenceTransport([answer(high_finding()), fresh_review.TransportError("boom")])
partial_code, partial_report = fresh_review.run(
    review_text="",
    diff_text=chunk_deck + chunk_b,
    api_key="k-test",
    transport=partial_transport,
    retries=1,
)
check(
    "a later chunk failure keeps the high finding already collected from an earlier chunk",
    partial_code == 1 and "BLOCKING" in partial_report and "Core/Deck.gd:42" in partial_report,
    partial_report,
)
first_fail_transport = SequenceTransport([fresh_review.TransportError("boom"), answer(high_finding())])
first_fail_code, first_fail_report = fresh_review.run(
    review_text="",
    diff_text=chunk_a + chunk_deck,
    api_key="k-test",
    transport=first_fail_transport,
    retries=1,
)
check(
    "an earlier chunk failure still reviews the later chunks",
    first_fail_code == 1
    and len(first_fail_transport.calls) == 2
    and "Core/Deck.gd:42" in first_fail_report
    and "chunk 1" in first_fail_report,
    first_fail_report,
)
empty_first_transport = SequenceTransport([answer(), fresh_review.TransportError("boom")])
empty_first_code, empty_first_report = fresh_review.run(
    review_text="",
    diff_text=chunk_deck + chunk_b,
    api_key="k-test",
    transport=empty_first_transport,
    retries=1,
)
check(
    "a partial fail-open review with no findings still reports the chunks it reviewed",
    empty_first_code == 0
    and "Review incomplete" in empty_first_report
    and "Fresh review did not run" not in empty_first_report,
    empty_first_report,
)
fc_partial_transport = SequenceTransport([answer(), fresh_review.TransportError("boom")])
fc_partial_code, fc_partial_report = fresh_review.run(
    review_text="",
    diff_text=chunk_deck + chunk_b,
    api_key="k-test",
    transport=fc_partial_transport,
    fail_closed=True,
    retries=1,
)
check(
    "fail-closed blocks a multi-chunk diff when any chunk fails",
    fc_partial_code == 1 and "failed closed" in fc_partial_report,
    fc_partial_report,
)
omitted_transport = SequenceTransport(
    [answer(*([medium_finding] * 10)), answer(*([medium_finding] * 10))]
)
omitted_code, omitted_report = fresh_review.run(
    review_text="",
    diff_text=chunk_a + chunk_deck,
    api_key="k-test",
    transport=omitted_transport,
)
omitted_count = 20 - fresh_review.MAX_FINDINGS
check(
    "findings cut by the MAX_FINDINGS cap are counted in the report",
    omitted_code == 0
    and f"{omitted_count} finding(s) beyond the {fresh_review.MAX_FINDINGS}-finding cap" in omitted_report,
    omitted_report,
)
retry_transport = SequenceTransport([fresh_review.TransportError("429"), answer()])
retry_code, retry_report = fresh_review.run(
    review_text="",
    diff_text=DIFF,
    api_key="k-test",
    transport=retry_transport,
    retries=2,
    retry_delay=0,
)
check(
    "a transient transport error is retried and the retry answers",
    retry_code == 0 and len(retry_transport.calls) == 2,
    retry_report,
)
persistent_transport = SequenceTransport([fresh_review.TransportError("429")] * 4)
persistent_code, persistent_report = fresh_review.run(
    review_text="",
    diff_text=DIFF,
    api_key="k-test",
    transport=persistent_transport,
    retries=3,
    retry_delay=0,
)
check(
    "a persistent transport error stops after the configured retry count",
    persistent_code == 0
    and len(persistent_transport.calls) == 3
    and "did not answer" in persistent_report,
    persistent_report,
)
check(
    "a one-way door escalates even an explicit reasoning effort",
    fresh_review.effective_reasoning_effort("ONE-WAY DOOR", "low") == "high",
)
check(
    "a safety-gate change escalates an explicit effort to high",
    fresh_review.effective_reasoning_effort("Safety gates changed: yes", "medium") == "high",
)
check(
    "a two-way leaf change keeps the configured reasoning effort",
    fresh_review.effective_reasoning_effort("Reversibility: two-way door", "low") == "low",
)
escalated = FakeTransport(answer())
fresh_review.run(
    review_text="Reversibility: ONE-WAY DOOR",
    diff_text=DIFF,
    api_key="k-test",
    api_url="https://openrouter.ai/api/v1/chat/completions",
    transport=escalated,
)
check(
    "a one-way door escalates OpenRouter reasoning effort to high",
    escalated.calls[0]["payload"]["reasoning"]["effort"] == "high",
    str(escalated.calls[0]["payload"].get("reasoning")),
)
check(
    "...and raises the output cap so high reasoning has room to answer",
    escalated.calls[0]["payload"]["max_tokens"] == fresh_review.HIGH_EFFORT_MAX_TOKENS,
    str(escalated.calls[0]["payload"].get("max_tokens")),
)


failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
shutil.rmtree(WORK, ignore_errors=True)
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
