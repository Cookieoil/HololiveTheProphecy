#!/usr/bin/env python3
"""External research a Plan model can read, without the raw page in its window.

    python Tools/fetch_research.py https://docs.godotengine.org/en/stable/classes/class_tween.html
    python Tools/fetch_research.py "https://www.youtube.com/watch?v=VIDEOID" --slug tween-talk
    python Tools/fetch_research.py talk.json3 --slug tween-talk --kind youtube
    python Tools/fetch_research.py <url> --digest-only      # judge it before capturing
    python Tools/fetch_research.py <url> --show             # print the captured body

Why this exists: the repository has no shortage of tools that answer questions about *this* tree
(`Tools/context_pack.py`, `Docs/symbols.tsv`, `repo_hydrate`) and `context7` answers for a library
whose docs it already holds. What it had no path for is the third source an engine upgrade actually
needs - a GDC talk, a Godot proposal thread, a Spine-Mono changelog, a blog post about the shader
technique someone just shipped. Piping one of those into the conversation costs 40-90 KB of HTML
boilerplate per page, and a YouTube link yields a consent wall rather than a transcript, so the Plan
model either burns its window or invents the content. This tool is the missing elbow: one URL in, a
bounded Markdown capture on disk plus a digest that names it.

Why the capture lands in `reports/` rather than in the tree: it is evidence for one decision, not
source of truth. `reports/` is gitignored, `Tools/ReportsDir.gd` and every other capture tool write
their own `.gdignore` there so the engine never imports a scraped page as a project resource, and a
citation that matters is lifted into the `PLAN.md` finding or the ADR - which is where a fact a
future session must see actually lives. Nothing here is a gate, and no gate depends on it.

Standard library only, like every tool in `Tools/`: `urllib` fetches, `html.parser` strips, `json`
and a balanced-bracket scan read the caption track out of the watch page, and `re` formats. A
third-party HTML-to-Markdown library would be one more install step that CI, a fresh clone and a
resumed session cannot count on - the same reason `Tools/repo_mcp.py` owns its own JSON-RPC framing
instead of depending on the MCP SDK.

YouTube transcripts: the watch page embeds `ytInitialPlayerResponse`, whose `captionTracks` array
carries a `baseUrl` per language, and requesting it with `fmt=json3` answers timed cue objects. That
is the cheap attempt and it is tried first, but YouTube now frequently answers a bare `timedtext`
request with `200` and a zero-byte body (the track wants a proof-of-origin token only a real player
mints), so the second attempt hands the id to `yt-dlp` when that binary is on PATH and reads the
VTT it writes. Both attempts failing is a refused call naming two recoveries - install `yt-dlp`, or
export the transcript from the video's own panel and pass it with `--transcript-file`, which the
parser accepts as `.json3`, `.vtt` or `.srt`. `yt-dlp` stays optional because a tool a fresh clone
cannot run is a tool the gates cannot trust; the local-file path needs nothing installed.

Exit codes: 0 the source was captured (or digested with `--digest-only`); 2 a refused call - an
unusable source, a fetch that failed, a video with no reachable transcript, or a capture that
already exists.
"""

from __future__ import annotations

import argparse
import datetime
import hashlib
import html
import http.client
import json
import os
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile
import urllib.error
import urllib.parse
import urllib.request
from html.parser import HTMLParser

RESEARCH_DIR = "reports/research"
GODOT_IGNORE = "reports/.gdignore"
GODOT_IGNORE_TEXT = "# Written by Tools/fetch_research.py - captured research, not project resources.\n"
USER_AGENT = "Mozilla/5.0 (compatible; HololiveTheProphecy research ingest; Tools/fetch_research.py)"
DEFAULT_TIMEOUT = 30
DEFAULT_MAX_CHARS = 120_000
MAX_RAW_BYTES = 8_000_000
DIGEST_HEADINGS = 8
SLUG_MAX = 48
CAPTION_MARKER = '"captionTracks":'
YTDLP = "yt-dlp"
# NARROW: `en.*` fans out to every locale; YouTube 429s part-way and yt-dlp still exits 1.
YTDLP_SUB_LANGS = "en,en-orig"
# ORDER: the free caption attempt runs first; yt-dlp is launched only if it came back empty.
CAPTION_RECOVERY = (
    "install `yt-dlp` on PATH (the tool uses it automatically) or export the transcript and pass "
    "it with --transcript-file"
)
# DROP: chrome, not content - a scraped cookie banner is a screenful nobody can cite.
DROPPED_ELEMENTS = frozenset(
    {
        "script", "style", "noscript", "template", "svg", "iframe", "form",
        "nav", "footer", "header", "aside", "button", "select", "option",
    }
)
HEADINGS = {"h1": 1, "h2": 2, "h3": 3, "h4": 4, "h5": 5, "h6": 6}
BLOCK_ELEMENTS = frozenset(
    {"p", "div", "section", "article", "main", "blockquote", "br", "tr", "dt", "dd", "figure"}
)
TIMESTAMP_PATTERN = re.compile(r"^\s*(\d{2}):(\d{2}):(\d{2})[.,](\d{3})\s*-->\s*")
XML_CUE = re.compile(r'<text start="([\d.]+)"[^>]*>(.*?)</text>', re.DOTALL)
# An auto track carries karaoke timing inside the cue text: `We're<00:00:19.039><c> no</c>`.
INLINE_TAG = re.compile(r"<[^>]*>")
# How far apart two cues can be and still be the same line scrolling - YouTube rolls at ~1 s.
ROLL_WINDOW_MS = 2000
SLUG_UNSAFE = re.compile(r"[^a-z0-9]+")
SPACE_RUN = re.compile(r"[ \t\u00a0]+")
BLANK_RUN = re.compile(r"\n{3,}")
# Sphinx and MkDocs permalink anchors carry a private-use glyph that would ride into every heading.
PRIVATE_USE = re.compile(r"[\ue000-\uf8ff\u200b-\u200f\ufeff]")


class ResearchError(ValueError):
    """A source this tool refuses, reported as the one line the caller can act on.

    Named apart from the builtin `ValueError` so a handler that wants "this URL is unusable" does
    not also swallow a parsing bug inside the tool itself - the same split `Tools/data_lookup.py`
    makes with `DataLookupError`.
    """


class MarkdownWriter(HTMLParser):
    """Turns an HTML page into the Markdown a Plan model cites: headings, lists, code, links.

    A hand-written collector rather than a library, because the shape that matters here is narrow
    and the failure a library hides is the one that costs a window: a page whose boilerplate is
    carried into the capture reads as content. Every element that is chrome is dropped by name,
    so a capture is the article and not the page it arrived in.
    """

    def __init__(self) -> None:
        super().__init__(convert_charrefs=True)
        self.parts: list[str] = []
        self.title = ""
        self._dropped = 0
        self._in_title = False
        self._in_pre = 0
        self._links: list[list[str]] = []

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        if tag in DROPPED_ELEMENTS:
            self._dropped += 1
            return
        if self._dropped:
            return
        if tag == "title":
            self._in_title = True
            return
        if tag in HEADINGS:
            self._emit("\n" + "#" * HEADINGS[tag] + " ")
            return
        if tag in BLOCK_ELEMENTS:
            self._emit("\n\n")
            return
        if tag in ("ul", "ol"):
            self._emit("\n")
            return
        if tag == "li":
            self._emit("\n- ")
            return
        if tag == "pre":
            self._in_pre += 1
            self._emit("\n```\n")
            return
        if tag == "code" and not self._in_pre:
            self._emit("`")
            return
        if tag in ("strong", "b"):
            self._emit("**")
            return
        if tag in ("em", "i"):
            self._emit("_")
            return
        if tag == "a":
            self._links.append([self._attribute(attrs, "href"), ""])
            return
        if tag in ("td", "th"):
            self._emit(" | ")

    def handle_endtag(self, tag: str) -> None:
        if tag in DROPPED_ELEMENTS:
            self._dropped = max(0, self._dropped - 1)
            return
        if self._dropped:
            return
        if tag == "title":
            self._in_title = False
            return
        if tag in HEADINGS or tag in BLOCK_ELEMENTS:
            self._emit("\n\n")
            return
        if tag == "li":
            self._emit("\n")
            return
        if tag == "pre":
            self._in_pre = max(0, self._in_pre - 1)
            self._emit("\n```\n")
            return
        if tag == "code" and not self._in_pre:
            self._emit("`")
            return
        if tag in ("strong", "b"):
            self._emit("**")
            return
        if tag in ("em", "i"):
            self._emit("_")
            return
        if tag == "a" and self._links:
            href, text = self._links.pop()
            label = PRIVATE_USE.sub("", " ".join(text.split())).strip()
            if not label and href.startswith("#"):
                return
            if not label:
                label = href
            self.parts.append(f"[{label}]({href})" if href and href != label else label)
            return
        if tag == "tr":
            self._emit("\n")

    def handle_data(self, data: str) -> None:
        if self._in_title:
            self.title += data
            return
        if self._dropped:
            return
        if self._links:
            self._links[-1][1] += data
            return
        if self._in_pre == 0:
            data = SPACE_RUN.sub(" ", data.replace("\r", " "))
        self._emit(data)

    def _emit(self, text: str) -> None:
        if not text:
            return
        if self._in_pre:
            self.parts.append(text)
            return
        self.parts.append(text)

    @staticmethod
    def _attribute(attrs: list[tuple[str, str | None]], name: str) -> str:
        for key, value in attrs:
            if key == name and value:
                return value
        return ""

    def markdown(self) -> str:
        text = PRIVATE_USE.sub("", "".join(self.parts).replace("\r", ""))
        text = BLANK_RUN.sub("\n\n", text)
        lines = [line.rstrip() for line in text.splitlines()]
        return "\n".join(lines).strip() + "\n"


def slugify(text: str, fallback: str = "capture") -> str:
    """A filename-safe slug from a title or a URL, capped so a long headline stays one line."""
    folded = SLUG_UNSAFE.sub("-", text.lower()).strip("-")
    if not folded:
        return fallback
    if len(folded) <= SLUG_MAX:
        return folded
    cut = folded[:SLUG_MAX]
    return cut.rsplit("-", 1)[0] or cut.strip("-")


def youtube_video_id(source: str) -> str:
    """The video id a YouTube URL names, or "" when the URL is not one this tool can read.

    Every share shape is accepted because the id is what the caption track is keyed by: a
    `youtu.be/ID` link from a chat, a `/shorts/ID`, an `/embed/ID` and the `watch?v=ID` page all
    resolve to the same transcript, and refusing two of the three would send a caller back to
    paste the raw link somewhere it cannot be read.
    """
    parsed = urllib.parse.urlparse(source)
    host = (parsed.netloc or "").lower()
    if host.startswith("www."):
        host = host[4:]
    if host not in {"youtube.com", "m.youtube.com", "music.youtube.com", "youtu.be"}:
        return ""
    if host == "youtu.be":
        candidate = parsed.path.lstrip("/").split("/")[0]
        return candidate if re.fullmatch(r"[A-Za-z0-9_-]{6,}", candidate) else ""
    query = urllib.parse.parse_qs(parsed.query)
    for key in ("v", "video_id"):
        values = query.get(key, [])
        if values and re.fullmatch(r"[A-Za-z0-9_-]{6,}", values[0]):
            return values[0]
    for marker in ("/shorts/", "/embed/", "/live/"):
        if marker in parsed.path:
            candidate = parsed.path.split(marker, 1)[1].split("/")[0]
            return candidate if re.fullmatch(r"[A-Za-z0-9_-]{6,}", candidate) else ""
    return ""


def fetch_url(url: str, timeout: int) -> str:
    """The response body of a URL, decoded; a failed fetch is a refused call, never an empty page."""
    request = urllib.request.Request(
        url, headers={"User-Agent": USER_AGENT, "Accept-Language": "en-US,en;q=0.9"}
    )
    try:
        with urllib.request.urlopen(request, timeout=timeout) as response:
            raw = response.read(MAX_RAW_BYTES)
            charset = response.headers.get_content_charset() or "utf-8"
    except (urllib.error.URLError, http.client.HTTPException, OSError, ValueError) as refusal:
        raise ResearchError(f"could not fetch `{url}`: {refusal}") from refusal
    try:
        return raw.decode(charset, errors="replace")
    except LookupError:
        return raw.decode("utf-8", errors="replace")


def read_local(path: pathlib.Path) -> str:
    """A local file's text, for a transcript export or a saved page."""
    try:
        return path.read_text(encoding="utf-8", errors="replace")
    except OSError as refusal:
        raise ResearchError(f"cannot read `{path}`: {refusal}") from refusal


def resolve_local(root: pathlib.Path, written: str) -> pathlib.Path:
    """A local source path, read against `--root` so a file beside the checkout resolves.

    `--root` is what the rest of the tool already means by "the checkout", and a caller naming
    `Docs/CODEBASE_MAP.md` expects that path to mean the same thing here it means to every other
    tool - resolving it against the process's working directory would make the answer depend on
    which directory the shell happened to be in.
    """
    candidate = pathlib.Path(written)
    return candidate if candidate.is_absolute() else root / candidate


def json_array_after(text: str, marker: str) -> list[object]:
    """The first JSON array following `marker`, read by bracket-matching and then parsed.

    A regex would have to guess where the array ends, and the watch page holds `captionTracks`
    inside a much larger object: one entry carries a nested `name` object, so a lazy match stops at
    the first `]` and a greedy one swallows the rest of the page. Counting brackets outside strings
    is the only reading that survives both.
    """
    start = text.find(marker)
    if start < 0:
        return []
    cursor = text.find("[", start + len(marker))
    if cursor < 0:
        return []
    depth = 0
    quote = ""
    escaped = False
    for index in range(cursor, len(text)):
        char = text[index]
        if escaped:
            escaped = False
            continue
        if char == "\\":
            escaped = True
            continue
        if quote:
            if char == quote:
                quote = ""
            continue
        if char in ('"', "'"):
            quote = char
            continue
        if char == "[":
            depth += 1
            continue
        if char == "]":
            depth -= 1
            if depth == 0:
                try:
                    parsed = json.loads(text[cursor : index + 1])
                except json.JSONDecodeError:
                    return []
                return parsed if isinstance(parsed, list) else []
    return []


def caption_tracks(page_html: str) -> list[dict[str, object]]:
    """The caption track objects the watch page embeds, in the order YouTube lists them."""
    tracks = json_array_after(page_html, CAPTION_MARKER)
    return [track for track in tracks if isinstance(track, dict)]


def caption_track_url(page_html: str, preferred_language: str = "en") -> str:
    """The timedtext URL of the best track on a watch page; a video with none is a refused call.

    Preference order is deliberate: a human-written English track beats an auto-transcript, because
    the numbers in a talk are exactly what speech recognition gets wrong, and a Plan model citing
    "0.35 s" out of a misheard "0.55 s" is worse than no citation at all.
    """
    tracks = caption_tracks(page_html)
    if not tracks:
        raise ResearchError(f"no caption track on that watch page - {CAPTION_RECOVERY}")
    language = preferred_language.lower()

    def rank(track: dict[str, object]) -> tuple[int, int]:
        code = str(track.get("languageCode") or track.get("langCode") or "").lower()
        automatic = 1 if str(track.get("kind") or "") == "asr" else 0
        return (0 if code.startswith(language) else 1, automatic)

    for track in sorted(tracks, key=rank):
        address = str(track.get("baseUrl") or "")
        if address:
            return address
    raise ResearchError(f"the caption track list on that page carries no baseUrl - {CAPTION_RECOVERY}")


def ytdlp_path() -> str:
    """The `yt-dlp` binary this checkout can use, or "" so the caller knows to skip it.

    Optional on purpose, the way `psql` and `actionlint` are optional to the sweep: requiring it
    would put a third-party install in front of a tool whose whole point is that a fresh clone
    works, and a machine without it still has `--transcript-file` for the same transcript.
    """
    return shutil.which(YTDLP) or ""


def pick_subtitle(produced: list[pathlib.Path]) -> pathlib.Path | None:
    """The best `.vtt` yt-dlp wrote: the English track before the original-language one.

    `en-orig` is the auto track in whatever language the video was spoken in, and on an
    English-language talk both files exist with the same words; on a translated one the `en`
    track is the translation a reader wants cited.
    """
    if not produced:
        return None
    for track in sorted(produced):
        if track.name.endswith(".en.vtt"):
            return track
    return sorted(produced)[0]


def transcript_via_ytdlp(video_id: str, timeout: int) -> str:
    """A `.vtt` transcript pulled by `yt-dlp`, or "" when the binary is absent or it failed.

    YouTube stopped answering a bare `timedtext` request in this checkout's region - every format
    came back `200` with a zero-byte body, because the track now needs a proof-of-origin token only
    a real player can mint - so the embed parse is the cheap attempt and this is the one that still
    works. A failure here is not an error: the caller composes the refusal, because only it knows
    both recoveries.

    The exit code is not the verdict: yt-dlp answers `1` when any track in the batch fails, so a
    rate-limited locale loses the run after the English file has already landed on disk. What was
    written is the evidence, and only an empty scratch directory is a failure.
    """
    binary = ytdlp_path()
    if not binary:
        return ""
    with tempfile.TemporaryDirectory(prefix="fetch-research-") as scratch:
        template = os.path.join(scratch, "%(id)s.%(ext)s")
        command = [
            binary,
            "--skip-download",
            "--write-subs",
            "--write-auto-subs",
            "--sub-langs",
            YTDLP_SUB_LANGS,
            "--sub-format",
            "vtt",
            "--no-progress",
            "-o",
            template,
            f"https://www.youtube.com/watch?v={video_id}",
        ]
        try:
            subprocess.run(
                command, capture_output=True, text=True, encoding="utf-8",
                errors="replace", check=False, timeout=max(30, timeout * 4),
            )
        except (OSError, subprocess.SubprocessError):
            return ""
        track = pick_subtitle(list(pathlib.Path(scratch).glob("*.vtt")))
        if track is None:
            return ""
        try:
            return track.read_text(encoding="utf-8", errors="replace")
        except OSError:
            return ""


def format_timestamp(milliseconds: int) -> str:
    """`[MM:SS]`, or `[H:MM:SS]` past an hour, so a citation points at a line a reader can scrub to."""
    total = max(0, int(milliseconds)) // 1000
    hours, remainder = divmod(total, 3600)
    minutes, seconds = divmod(remainder, 60)
    if hours:
        return f"[{hours}:{minutes:02d}:{seconds:02d}]"
    return f"[{minutes:02d}:{seconds:02d}]"


def cues_from_json3(text: str) -> list[tuple[int, str]]:
    """Timed cues out of a YouTube `fmt=json3` payload: `(offset_ms, text)` in page order."""
    try:
        payload = json.loads(text)
    except json.JSONDecodeError as refusal:
        raise ResearchError(f"that transcript is not the JSON3 cue format: {refusal}") from refusal
    events = payload.get("events") if isinstance(payload, dict) else None
    if not isinstance(events, list):
        raise ResearchError("that transcript has no `events` list - is it a JSON3 caption track?")
    cues: list[tuple[int, str]] = []
    for event in events:
        if not isinstance(event, dict):
            continue
        segments = event.get("segs")
        if not isinstance(segments, list):
            continue
        spoken = "".join(
            str(segment.get("utf8") or "")
            for segment in segments
            if isinstance(segment, dict)
        )
        spoken = " ".join(spoken.split())
        if spoken:
            cues.append((int(event.get("tStartMs") or 0), spoken))
    return cues


def cues_from_xml(markup: str) -> list[tuple[int, str]]:
    """Timed cues out of the XML the timedtext endpoint answers when it ignores `fmt=json3`."""
    cues: list[tuple[int, str]] = []
    for match in XML_CUE.finditer(markup):
        spoken = " ".join(html.unescape(match.group(2)).split())
        spoken = re.sub(r"<[^>]+>", "", spoken).strip()
        if spoken:
            cues.append((int(float(match.group(1)) * 1000), spoken))
    return cues


def collapse_rolling_cues(cues: list[tuple[int, str]]) -> list[tuple[int, str]]:
    """Drop the half-line a scrolling caption prints again a moment later.

    An auto track rolls rather than replacing: cue N is a strict prefix of cue N+1 a second
    later, so the raw captures a reader would get read every phrase twice, once truncated. The
    longer line keeps the words and the later offset keeps the citation honest. The window is
    what tells a roll from a genuinely repeated phrase - "no no no" spoken twice is kept.
    """
    kept: list[tuple[int, str]] = []
    for offset, spoken in cues:
        if kept:
            last_offset, last_spoken = kept[-1]
            if offset - last_offset <= ROLL_WINDOW_MS:
                if spoken == last_spoken:
                    continue
                if spoken.startswith(last_spoken):
                    kept[-1] = (offset, spoken)
                    continue
        kept.append((offset, spoken))
    return kept


def cues_from_vtt(text: str) -> list[tuple[int, str]]:
    """Timed cues out of a WebVTT `.vtt` file, which is what a browser download hands back."""
    cues: list[tuple[int, str]] = []
    pending: int | None = None
    for line in text.splitlines():
        stamp = TIMESTAMP_PATTERN.match(line)
        if stamp:
            hours, minutes, seconds, millis = (int(part) for part in stamp.groups())
            pending = ((hours * 60 + minutes) * 60 + seconds) * 1000 + millis
            continue
        cleaned = " ".join(html.unescape(INLINE_TAG.sub("", line)).split())
        if pending is None or not cleaned or cleaned.startswith(("NOTE", "WEBVTT")):
            continue
        cues.append((pending, cleaned))
        pending = None
    return collapse_rolling_cues(cues)


def transcript_cues(text: str) -> list[tuple[int, str]]:
    """Timed cues from whichever transcript shape was handed over, or an untimed fallback body.

    A shape this tool cannot time is not a refusal: a pasted summary or a `--show-transcript` dump
    is still research a Plan model can cite, so it becomes one cue with an empty stamp and the
    caller is told the timestamps are missing rather than being sent away.
    """
    stripped = text.lstrip()
    if stripped.startswith("{"):
        return cues_from_json3(text)
    if "<text" in text:
        return cues_from_xml(text)
    if "WEBVTT" in text or TIMESTAMP_PATTERN.search(text):
        return cues_from_vtt(text)
    return [(0, line.strip()) for line in text.splitlines() if line.strip()]


def format_transcript(cues: list[tuple[int, str]]) -> str:
    """The capture body: one stamped line per cue, `[MM:SS] what was said`."""
    if not cues:
        return ""
    timed = any(offset for offset, _ in cues)
    if not timed:
        return "\n".join(spoken for _, spoken in cues) + "\n"
    return "\n".join(f"{format_timestamp(offset)} {spoken}" for offset, spoken in cues) + "\n"


def html_to_markdown(page: str) -> tuple[str, str]:
    """`(title, markdown)` for an HTML page, with the chrome removed."""
    writer = MarkdownWriter()
    writer.feed(page)
    writer.close()
    return " ".join(writer.title.split()), writer.markdown()


def truncate(body: str, max_chars: int) -> tuple[str, bool]:
    """The body cut to the budget, with a note that says it was cut and how to see the rest."""
    if len(body) <= max_chars:
        return body, False
    note = (
        f"\n[capture truncated at {max_chars} characters - raise --max-chars, "
        "or read the source at the URL above]\n"
    )
    return body[:max_chars] + note, True


def headings_of(body: str, limit: int) -> tuple[list[str], int]:
    """The capture's Markdown headings, up to `limit`, and how many there were in total."""
    found = [
        line.lstrip("#").strip()
        for line in body.splitlines()
        if line.startswith("#") and line.lstrip("#").strip()
    ]
    return found[:limit], len(found)


def build_capture(source: str, kind: str, title: str, body: str, truncated: bool) -> str:
    """The capture file: a citation header a reader can verify, then the body itself."""
    digest = hashlib.sha256(body.encode("utf-8")).hexdigest()[:16]
    fetched = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    header = [
        "---",
        f"source: {source}",
        f"kind: {kind}",
        f"title: {title or 'capture'}",
        f"fetched: {fetched}",
        f"sha256: {digest}",
        f"chars: {len(body)}",
        f"truncated: {'true' if truncated else 'false'}",
        "---",
        "",
    ]
    opening = "" if body.lstrip().startswith("# ") else f"# {title or 'capture'}\n\n"
    return "\n".join(header) + opening + body


def local_directory(root: pathlib.Path, out: str | None) -> pathlib.Path:
    """Where captures land: `--out` (relative to the checkout) or the default `reports/research`."""
    if out:
        candidate = pathlib.Path(out)
        return candidate if candidate.is_absolute() else root / candidate
    return root / RESEARCH_DIR


def display_path(path: pathlib.Path, root: pathlib.Path) -> str:
    """The capture's path as the caller wrote it: relative to the checkout, forward slashes."""
    try:
        return path.resolve().relative_to(root.resolve()).as_posix()
    except ValueError:
        return path.as_posix()


def write_capture(root: pathlib.Path, target: pathlib.Path, text: str) -> None:
    """Write the capture, creating `reports/` and its `.gdignore` so the engine never imports one."""
    target.parent.mkdir(parents=True, exist_ok=True)
    ignore = root / GODOT_IGNORE
    if not ignore.exists():
        ignore.parent.mkdir(parents=True, exist_ok=True)
        ignore.write_text(GODOT_IGNORE_TEXT, encoding="utf-8")
    target.write_text(text, encoding="utf-8")


def title_from_page(page: str) -> str:
    """The watch page's own `<title>`, so a transcript capture is named after the talk."""
    writer = MarkdownWriter()
    writer.feed(page)
    writer.close()
    return " ".join(writer.title.split())


def embed_transcript(video_id: str, timeout: int) -> tuple[str, str]:
    """`(page title, transcript)` read from the watch page's own caption track; "" when empty.

    The title is worth the second return value: the page carries the talk's real name and a capture
    named `youtube-dqw4w9wgxcq.md` is one a reader has to open to identify.
    """
    page = fetch_url(f"https://www.youtube.com/watch?v={video_id}", timeout)
    title = title_from_page(page)
    try:
        address = caption_track_url(page)
    except ResearchError:
        return title, ""
    separator = "&" if "?" in address else "?"
    track = fetch_url(address + separator + "fmt=json3", timeout)
    return title, format_transcript(transcript_cues(track))


def collect(source: str, arguments: argparse.Namespace, root: pathlib.Path) -> tuple[str, str, str]:
    """`(title, body, kind)` for the requested source, or a `ResearchError` naming the recovery.

    A local transcript wins over the URL whether or not the URL is a YouTube one: the common case
    is a video whose captions the tool cannot reach (an age wall, a consent page, a non-English
    track) and the caller already has the export, so requiring them to strip the URL would be the
    hand-holding this tool exists to remove.
    """
    if arguments.transcript_file:
        written = resolve_local(root, arguments.transcript_file)
        cues = transcript_cues(read_local(written))
        body = format_transcript(cues)
        if not body.strip():
            raise ResearchError(f"`{written}` carried no transcript text")
        return arguments.title or written.stem, body, "transcript"

    video_id = youtube_video_id(source)
    if video_id:
        page_title, body = embed_transcript(video_id, arguments.timeout)
        if not body.strip():
            pulled = transcript_via_ytdlp(video_id, arguments.timeout)
            body = format_transcript(transcript_cues(pulled)) if pulled else ""
        if not body.strip():
            raise ResearchError(f"no transcript came back for that video - {CAPTION_RECOVERY}")
        return arguments.title or page_title or f"YouTube {video_id}", body, "transcript"

    parsed = urllib.parse.urlparse(source)
    if parsed.scheme in ("http", "https"):
        raw = fetch_url(source, arguments.timeout)
        if parsed.path.lower().endswith((".json3", ".vtt", ".srt")):
            body = format_transcript(transcript_cues(raw))
            fallback = pathlib.PurePosixPath(parsed.path).stem or parsed.netloc
            return arguments.title or fallback, body, "transcript"
        title, body = html_to_markdown(raw)
        fallback = pathlib.PurePosixPath(parsed.path).stem or parsed.netloc
        if not body.strip():
            raise ResearchError(f"`{source}` produced no readable text - is it a page or a PDF?")
        return arguments.title or title or fallback, body, "page"
    if parsed.scheme:
        raise ResearchError(
            f"`{parsed.scheme}` is not a source this tool reads - pass an http(s) URL or a local file"
        )

    text = read_local(resolve_local(root, source))
    stem = pathlib.Path(source).stem
    if pathlib.Path(source).suffix.lower() in (".html", ".htm"):
        title, body = html_to_markdown(text)
        return arguments.title or title or stem, body, "page"
    if pathlib.Path(source).suffix.lower() in (".md", ".txt", ".rst"):
        return arguments.title or stem, text, "file"
    return arguments.title or stem, format_transcript(transcript_cues(text)), "transcript"


def digest_report(
    source: str, kind: str, title: str, body: str, saved: str | None, tokens: int
) -> str:
    """The screen a caller reads instead of the capture: what it is, where it landed, what is in it."""
    found, total = headings_of(body, DIGEST_HEADINGS)
    lines = [
        f"fetch_research: {title or 'capture'}",
        f"  source     {source}",
        f"  kind       {kind}",
    ]
    if saved is None:
        lines.append("  capture    (not written - --digest-only)")
    else:
        lines.append(f"  capture    {saved}  ({len(body):,} chars, ~{tokens:,} tokens)")
    lines.append(f"  headings   {total}")
    for index, heading in enumerate(found, start=1):
        lines.append(f"    {index}. {heading}")
    if total > len(found):
        lines.append(f"    ... and {total - len(found)} more")
    return "\n".join(lines)


def next_line(saved: str | None) -> str:
    """The one line that tells the caller what to do next, in the repository's `next:` shape."""
    if saved is None:
        return "next: re-run without --digest-only to keep the capture, or add --show to print it"
    return f"next: read {saved} with a line range, or add --show to print the whole body"


def build_parser() -> argparse.ArgumentParser:
    """The command line: one source, and the budgets a bounded capture needs."""
    parser = argparse.ArgumentParser(
        description="Capture external research (a page or a talk) as bounded Markdown."
    )
    parser.add_argument(
        "source", help="An http(s) URL or a local .html/.md/.json3/.vtt/.srt/.txt file."
    )
    parser.add_argument("--root", default=".", help="The checkout to read and write (default: cwd).")
    parser.add_argument("--out", default=None, help=f"Capture directory (default: {RESEARCH_DIR}).")
    parser.add_argument("--slug", default=None, help="Capture file name, without the extension.")
    parser.add_argument("--title", default=None, help="Capture title when the source carries none.")
    parser.add_argument(
        "--transcript-file",
        default=None,
        help="A local transcript to read instead of fetching the video's caption track.",
    )
    parser.add_argument(
        "--timeout", type=int, default=DEFAULT_TIMEOUT, help=f"Fetch timeout (default {DEFAULT_TIMEOUT}s)."
    )
    parser.add_argument(
        "--max-chars",
        type=int,
        default=DEFAULT_MAX_CHARS,
        help=f"Body budget before it is cut (default {DEFAULT_MAX_CHARS}).",
    )
    parser.add_argument(
        "--digest-only", action="store_true", help="Print the digest without writing a capture."
    )
    parser.add_argument("--show", action="store_true", help="Print the body as well as the digest.")
    parser.add_argument("--force", action="store_true", help="Overwrite a capture that exists.")
    return parser


def main(argv: list[str]) -> int:
    # ENCODING: cp1252 aborts on a CJK caption, so both streams are reconfigured to UTF-8 first.
    for stream in (sys.stdout, sys.stderr):
        reconfigure = getattr(stream, "reconfigure", None)
        if reconfigure is not None:
            reconfigure(encoding="utf-8", errors="replace")

    arguments = build_parser().parse_args(argv)
    root = pathlib.Path(arguments.root)
    if not root.is_dir():
        print(f"fetch_research: {arguments.root} is not a directory", file=sys.stderr)
        return 2
    try:
        title, body, kind = collect(arguments.source, arguments, root)
    except ResearchError as refusal:
        print(f"fetch_research: {refusal}", file=sys.stderr)
        return 2
    body, truncated = truncate(body, max(1, arguments.max_chars))
    saved: str | None = None
    if not arguments.digest_only:
        target = local_directory(root, arguments.out) / (
            (arguments.slug or slugify(title or arguments.source)) + ".md"
        )
        if target.exists() and not arguments.force:
            print(
                f"fetch_research: `{display_path(target, root)}` already exists - pass --force to "
                "overwrite it, or --slug to keep both",
                file=sys.stderr,
            )
            return 2
        write_capture(root, target, build_capture(arguments.source, kind, title, body, truncated))
        saved = display_path(target, root)
    print(digest_report(arguments.source, kind, title, body, saved, len(body) // 4))
    if arguments.show:
        print("")
        print(body)
    print(next_line(saved))
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))

