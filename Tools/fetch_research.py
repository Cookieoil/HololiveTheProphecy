#!/usr/bin/env python3
"""External research a Plan model can read, without the raw page in its window.

    python Tools/fetch_research.py https://docs.godotengine.org/en/stable/classes/class_tween.html
    python Tools/fetch_research.py "https://www.youtube.com/watch?v=VIDEOID" --slug tween-talk
    python Tools/fetch_research.py talk.json3 --slug tween-talk --kind youtube
    python Tools/fetch_research.py <url> --digest-only      # judge it before capturing
    python Tools/fetch_research.py <url> --show             # print the captured body
    python Tools/fetch_research.py "https://host/anim.gif" --fetch-media   # save it, tile a gif
    python Tools/fetch_research.py --search "godot tween easing"          # ranked URLs, read-only
    python Tools/fetch_research.py <url> <url> --digest-only --grep tween # parallel batch + filter
    python Tools/fetch_research.py --research "godot tween easing" --top 5 --digest-only

Why this exists: the repository has no shortage of tools that answer questions about *this* tree
(`Tools/context_pack.py`, `Docs/symbols.tsv`) and `context7` answers for a library
whose docs it already holds. What it had no path for is the third source an engine upgrade actually
needs - a GDC talk, a Godot proposal thread, a Spine-Mono changelog, a blog post about the shader
technique someone just shipped. Piping one of those into the conversation costs 40-90 KB of HTML
boilerplate per page, and a YouTube link yields a consent wall rather than a transcript, so the Plan
model either burns its window or invents the content. This tool is the missing elbow: one URL in, a
bounded Markdown capture on disk plus a digest that names it.

Discovery and batch: research is usually several pages and a Plan model cannot spend a turn per page.
`--search` asks Jina Search (`s.jina.ai`) when `JINA_API_KEY` is set in the environment or the
gitignored `.env`, and falls back to Bing's RSS answer (`format=rss`) when no key is present or
Jina refuses - every keyless HTML engine tested answers a stdlib fetch with a wall (DuckDuckGo a
challenge, Mojeek a captcha, Brave 429, Jina Search 401). `--research` chains that search into a
positional list of URLs fetched through one `ThreadPoolExecutor`, and `--grep`/`--query` narrows
each body to matching lines with line numbers. With `--digest-only` every one of those modes writes
nothing, so a plan-mode turn can research read-only.

The Jina key: `JINA_API_KEY` from the environment (first) or `<root>/.env` (gitignored) upgrades
both Jina endpoints - `s.jina.ai` for search and `r.jina.ai` for the reader fallback. It is sent
only to those two hosts, never printed and never written into a capture.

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

Bot walls: a page behind a JavaScript challenge answers a plain fetch with `403`. The User-Agent here
is an honest tool token rather than a spoofed browser, which most walls now serve, but a stricter one
still refuses it - so a `403`/`429`/`503` on a public URL is retried once through the reader proxy at
`https://r.jina.ai/` (authenticated with the same `JINA_API_KEY` when set), and the capture's header
records `via: jina-reader`. A `404`, a private host or `--no-fallback` is refused at once, because
the proxy cannot fix a wrong URL and a third party must never be handed an internal one. Images stay
in the capture as `![alt](url)`; `--fetch-media` pulls
one under `reports/research/media` and, for a gif, tiles the whole animation into a contact sheet when
`ffmpeg` is on PATH (optional, exactly as `yt-dlp` is).

Exit codes: 0 the source was captured (or digested with `--digest-only`) and for a batch any source
that answered; 2 a refused call - an unusable source, a failed fetch, a video with no reachable
transcript, an existing capture, or a batch where every source refused.
"""

from __future__ import annotations

import argparse
import concurrent.futures
import datetime
import hashlib
import html
import http.client
import ipaddress
import json
import math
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
from typing import NamedTuple

RESEARCH_DIR = "reports/research"
GODOT_IGNORE = "reports/.gdignore"
GODOT_IGNORE_TEXT = "# Written by Tools/fetch_research.py - captured research, not project resources.\n"
USER_AGENT = "HololiveTheProphecy-Research/1.0 (+Tools/fetch_research.py)"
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
JINA_READER = "https://r.jina.ai/"
JINA_VIA = "jina-reader"
JINA_SEARCH = "https://s.jina.ai/"
JINA_ENV = "JINA_API_KEY"
JINA_SEARCH_VIA = "jina-search"
BING_VIA = "bing-rss"
# QUOTA: search lists results only; --research fetches the pages itself, so bodies are skipped.
JINA_NO_CONTENT = "no-content"
# FALLBACK: only a status a bot wall sends; a 404 is a wrong URL the proxy could not answer either.
FALLBACK_STATUSES = frozenset({403, 429, 503})
BLOCKED_HOSTS = frozenset({"localhost", "localhost.localdomain"})
PRIVATE_SUFFIXES = (".local", ".internal")
MEDIA_DIR = "reports/research/media"
MEDIA_SUFFIXES = (".png", ".jpg", ".jpeg", ".gif", ".webp")
MEDIA_TYPES = {"image/png": ".png", "image/jpeg": ".jpg", "image/gif": ".gif", "image/webp": ".webp"}
# MAGIC: a bot wall answers 200 with HTML under an image URL, so the bytes decide what was stored.
IMAGE_SIGNATURES = (
    (b"\x89PNG\r\n\x1a\n", ".png"),
    (b"\xff\xd8\xff", ".jpg"),
    (b"GIF87a", ".gif"),
    (b"GIF89a", ".gif"),
)
# SHEET: cap the tile count so a long gif stays one readable image; the sample spans every frame.
CONTACT_SHEET_SAMPLES = 12
CONTACT_SHEET_COLUMNS = 4
FFMPEG = "ffmpeg"
FFPROBE = "ffprobe"
IMAGE_MARKER = re.compile(r"!\[[^\]]*\]\(")
# SEARCH: Bing format=rss is the keyless shape a stdlib fetch parses; DDG/Mojeek/Brave wall.
SEARCH_URL = "https://www.bing.com/search"
SEARCH_FORMAT = "rss"
DEFAULT_TOP_RESULTS = 5
DEFAULT_WORKERS = 4
MAX_WORKERS = 8
DEFAULT_MAX_MATCHES = 5
BATCH_HEADINGS = 4
PREVIEW_CHARS = 200
MATCH_PREVIEW_CHARS = 160
RSS_ITEM = re.compile(r"<item>(.*?)</item>", re.DOTALL)
SINGLE_ONLY_FLAGS = (
    ("slug", "--slug"),
    ("title", "--title"),
    ("transcript_file", "--transcript-file"),
    ("show", "--show"),
    ("fetch_media", "--fetch-media"),
)


class ResearchError(ValueError):
    """A source this tool refuses, reported as the one line the caller can act on.

    Named apart from the builtin `ValueError` so a handler that wants "this URL is unusable" does
    not also swallow a parsing bug inside the tool itself - the same split `Tools/data_lookup.py`
    makes with `DataLookupError`.
    """


class FetchError(ResearchError):
    """A direct HTTP fetch answered a status the fallback ladder can act on, carrying the code.

    Split from `ResearchError` so `fetch_page` falls back on a bot wall's 403 and still refuses a
    404 at once: only the status tells the two apart, and re-parsing the message for it would make
    the ladder depend on how a sentence is phrased.
    """

    def __init__(self, message: str, status: int | None = None) -> None:
        super().__init__(message)
        self.status = status


class SearchResult(NamedTuple):
    """One ranked web result: its title, the URL a fetch can take, and a bounded snippet."""

    title: str
    url: str
    snippet: str


class SearchAnswer(NamedTuple):
    """A ranked result list plus the engine that answered, so the header can name it."""

    results: list[SearchResult]
    via: str
    note: str = ""


class SourceOutcome(NamedTuple):
    """One source's fate in a batch: the fetched body, or the refusal that replaced it."""

    source: str
    title: str = ""
    body: str = ""
    kind: str = ""
    via: str = ""
    error: str = ""


class MarkdownWriter(HTMLParser):
    """Turns an HTML page into the Markdown a Plan model cites: headings, lists, code, links.

    A hand-written collector rather than a library, because the shape that matters here is narrow
    and the failure a library hides is the one that costs a window: a page whose boilerplate is
    carried into the capture reads as content. Every element that is chrome is dropped by name,
    so a capture is the article and not the page it arrived in.
    """

    def __init__(self, base_url: str = "") -> None:
        super().__init__(convert_charrefs=True)
        self.parts: list[str] = []
        self.title = ""
        self._base_url = base_url
        self._dropped = 0
        self._in_title = False
        self._in_pre = 0
        self._links: list[list[str]] = []
        self._link_image: list[bool] = []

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
            self._link_image.append(False)
            return
        if tag == "img":
            if self._link_image:
                self._link_image[-1] = True
            self._emit(self._image(attrs))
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
            had_image = self._link_image.pop() if self._link_image else False
            label = PRIVATE_USE.sub("", " ".join(text.split())).strip()
            if not label and (href.startswith("#") or had_image):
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

    def _image(self, attrs: list[tuple[str, str | None]]) -> str:
        """`![alt](src)` with the source resolved against the page, skipping inline data blobs.

        A page whose visuals are dropped reads to a Plan model as prose-only and hides the one thing
        an art or HUD reference is cited for - the picture itself and the URL that still serves it.
        """
        source = self._attribute(attrs, "src")
        if not source or source.startswith("data:"):
            return ""
        resolved = urllib.parse.urljoin(self._base_url, source) if self._base_url else source
        alt = " ".join(self._attribute(attrs, "alt").split()).replace("[", "(").replace("]", ")")
        return f"\n![{alt}]({resolved})\n"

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


def fetch_url(url: str, timeout: int, headers: dict[str, str] | None = None) -> str:
    """The response body of a URL, decoded; a failed fetch is a refused call, never an empty page."""
    request_headers = {"User-Agent": USER_AGENT, "Accept-Language": "en-US,en;q=0.9"}
    if headers:
        request_headers.update(headers)
    request = urllib.request.Request(url)
    for name, value in request_headers.items():
        # REDIRECT: urllib copies headers onto a redirect, so the bearer token must not live there.
        if name.lower() == "authorization":
            request.add_unredirected_header(name, value)
        else:
            request.add_header(name, value)
    try:
        with urllib.request.urlopen(request, timeout=timeout) as response:
            raw = response.read(MAX_RAW_BYTES)
            charset = response.headers.get_content_charset() or "utf-8"
    except urllib.error.HTTPError as refusal:
        raise FetchError(f"could not fetch `{url}`: {refusal}", refusal.code) from refusal
    except (urllib.error.URLError, http.client.HTTPException, OSError, ValueError) as refusal:
        raise ResearchError(f"could not fetch `{url}`: {refusal}") from refusal
    try:
        return raw.decode(charset, errors="replace")
    except LookupError:
        return raw.decode("utf-8", errors="replace")


def _looks_like_shorthand_ip(host: str) -> bool:
    """A dotted host whose every label is decimal or hex - the shorthand IPv4 urllib still accepts."""
    for label in host.split("."):
        if label.isdigit():
            continue
        if label[:2].lower() == "0x" and label[2:] and all(
            char in "0123456789abcdefABCDEF" for char in label[2:]
        ):
            continue
        return False
    return True


def is_public_http(url: str) -> bool:
    """Whether a URL is a public http(s) target the reader proxy may be asked about.

    The proxy is a third party, so an internal host is never handed to it: a private IP, a loopback,
    a `.local` mDNS name, a bare `localhost`, a single-label intranet name, a credential-bearing URL
    or the proxy itself is answered here rather than leaked outwards.
    """
    parsed = urllib.parse.urlparse(url)
    if parsed.scheme not in ("http", "https"):
        return False
    if parsed.username or parsed.password:
        return False
    host = (parsed.hostname or "").lower().rstrip(".")
    if not host or host in BLOCKED_HOSTS or host.endswith(PRIVATE_SUFFIXES):
        return False
    if host == urllib.parse.urlparse(JINA_READER).hostname:
        return False
    try:
        address = ipaddress.ip_address(host)
    except ValueError:
        return "." in host and not _looks_like_shorthand_ip(host)
    return not (
        address.is_private or address.is_loopback or address.is_link_local
        or address.is_reserved or address.is_multicast or address.is_unspecified
    )


def reader_title(text: str) -> str:
    """The `Title:` line the reader proxy puts above a capture, or \"\" when it carries none."""
    for line in text.splitlines()[:6]:
        if line.startswith("Title:"):
            return " ".join(line[len("Title:"):].split())
    return ""


def dotenv_value(path: pathlib.Path, name: str) -> str:
    """The `NAME=value` a `.env` file holds, with comments, blank lines and quotes stripped."""
    try:
        text = path.read_text(encoding="utf-8-sig", errors="replace")
    except OSError:
        return ""
    for line in text.splitlines():
        stripped = line.strip()
        if not stripped or stripped.startswith("#") or "=" not in stripped:
            continue
        key, _, value = stripped.partition("=")
        if key.strip() != name:
            continue
        cleaned = value.strip()
        if cleaned[:1] in ("'", '"'):
            closing = cleaned.find(cleaned[0], 1)
            if closing > 0:
                return cleaned[1:closing]
        cleaned = re.split(r"\s+#", cleaned, maxsplit=1)[0]
        return cleaned.strip()
    return ""


def jina_api_key(root: pathlib.Path) -> str:
    """The Jina key: the environment wins, then the gitignored `<root>/.env`; "" when unset."""
    from_env = os.environ.get(JINA_ENV, "").strip()
    return from_env or dotenv_value(root / ".env", JINA_ENV)


def jina_auth(key: str) -> dict[str, str]:
    """The header both Jina endpoints read; attached to `s.jina.ai`/`r.jina.ai` and nowhere else."""
    return {"Authorization": f"Bearer {key}"}


def fetch_reader(url: str, timeout: int, api_key: str = "") -> str:
    """The reader proxy's answer for a public URL, authenticated when a Jina key is set."""
    if not api_key:
        return fetch_url(JINA_READER + url, timeout)
    try:
        return fetch_url(JINA_READER + url, timeout, headers=jina_auth(api_key))
    except ResearchError as refusal:
        print(f"fetch_research: r.jina.ai failed with the key ({refusal}); retrying keyless", file=sys.stderr)
        return fetch_url(JINA_READER + url, timeout)


def fetch_page(
    url: str, timeout: int, allow_fallback: bool = True, api_key: str = ""
) -> tuple[str, str]:
    """`(body, via)` for a page: direct first, the public reader proxy on a status it can answer.

    A bot wall answers the honest User-Agent with a 403 a plain fetch cannot solve, so the proxy is
    the second attempt - but only for a public URL and only on a status it can actually fix. A 404 or
    a private host is refused at once, because the proxy would only repeat the answer or leak it.
    """
    try:
        return fetch_url(url, timeout), "direct"
    except FetchError as refusal:
        if not (allow_fallback and refusal.status in FALLBACK_STATUSES and is_public_http(url)):
            raise
    return fetch_reader(url, timeout, api_key), JINA_VIA


def fetch_binary(url: str, timeout: int) -> tuple[bytes, str]:
    """The raw bytes and content type of an image; a failed fetch is a refused call, not empty bytes."""
    request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT, "Accept": "*/*"})
    try:
        with urllib.request.urlopen(request, timeout=timeout) as response:
            data = response.read(MAX_RAW_BYTES + 1)
            content_type = response.headers.get_content_type() or ""
    except (urllib.error.URLError, http.client.HTTPException, OSError, ValueError) as refusal:
        raise ResearchError(f"could not fetch `{url}`: {refusal}") from refusal
    if len(data) > MAX_RAW_BYTES:
        raise ResearchError(
            f"`{url}` is larger than the {MAX_RAW_BYTES:,}-byte media budget - save it by hand"
        )
    return data, content_type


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


def html_to_markdown(page: str, base_url: str = "") -> tuple[str, str]:
    """`(title, markdown)` for an HTML page, image URLs resolved against `base_url` when given."""
    writer = MarkdownWriter(base_url)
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


def count_images(body: str) -> int:
    """How many Markdown image references a capture keeps, so a page's visuals are not invisible."""
    return len(IMAGE_MARKER.findall(body))


def capture_prefix(
    source: str, kind: str, title: str, body: str, truncated: bool, via: str = "direct"
) -> str:
    """Everything a capture writes above its body: the citation header and the opening title."""
    digest = hashlib.sha256(body.encode("utf-8")).hexdigest()[:16]
    fetched = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    header = [
        "---",
        f"source: {source}",
        f"kind: {kind}",
        f"via: {via}",
        f"title: {title or 'capture'}",
        f"fetched: {fetched}",
        f"sha256: {digest}",
        f"chars: {len(body)}",
        f"truncated: {'true' if truncated else 'false'}",
        "---",
        "",
    ]
    opening = "" if body.lstrip().startswith("# ") else f"# {title or 'capture'}\n\n"
    return "\n".join(header) + opening


def build_capture(
    source: str, kind: str, title: str, body: str, truncated: bool, via: str = "direct"
) -> str:
    """The capture file: a citation header a reader can verify, then the body itself."""
    return capture_prefix(source, kind, title, body, truncated, via) + body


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


def ensure_gdignore(root: pathlib.Path) -> None:
    """Write `reports/.gdignore` once so the engine never imports a capture or a downloaded image."""
    ignore = root / GODOT_IGNORE
    if ignore.exists():
        return
    ignore.parent.mkdir(parents=True, exist_ok=True)
    ignore.write_text(GODOT_IGNORE_TEXT, encoding="utf-8")


def write_capture(root: pathlib.Path, target: pathlib.Path, text: str) -> None:
    """Write the capture, creating `reports/` and its `.gdignore` so the engine never imports one."""
    target.parent.mkdir(parents=True, exist_ok=True)
    ensure_gdignore(root)
    target.write_text(text, encoding="utf-8")


def media_extension(url: str, content_type: str) -> str:
    """The stored suffix for an image URL: its own extension, else the server's content type.

    A bot wall or hotlink page answers `200` with HTML under an image URL, so a declared non-image
    type wins over the suffix; the bytes are checked again with `sniff_image` after the download.
    """
    declared = content_type.split(";", 1)[0].strip().lower()
    if declared and not declared.startswith("image/") and declared != "application/octet-stream":
        return ""
    suffix = pathlib.PurePosixPath(urllib.parse.urlparse(url).path).suffix.lower()
    if suffix in MEDIA_SUFFIXES:
        return ".jpg" if suffix == ".jpeg" else suffix
    return MEDIA_TYPES.get(declared, "")


def sniff_image(data: bytes) -> str:
    """The suffix the bytes themselves declare, or "" when they are not a stored image."""
    for signature, suffix in IMAGE_SIGNATURES:
        if data.startswith(signature):
            return suffix
    if data[:4] == b"RIFF" and data[8:12] == b"WEBP":
        return ".webp"
    return ""


def _to_int(value: str) -> int:
    try:
        return int(float(value.strip()))
    except (TypeError, ValueError):
        return 0


def _to_float(value: str) -> float:
    try:
        return float(value.strip())
    except (TypeError, ValueError):
        return 0.0


def probe_gif(path: pathlib.Path) -> tuple[int, float]:
    """`(frame count, duration seconds)` out of `ffprobe`, or `(0, 0.0)` when it cannot tell."""
    binary = shutil.which(FFPROBE)
    if not binary:
        return 0, 0.0
    command = [
        binary, "-v", "error", "-count_frames", "-select_streams", "v:0",
        "-show_entries", "stream=nb_read_frames:format=duration",
        "-of", "default=noprint_wrappers=1", str(path),
    ]
    try:
        done = subprocess.run(
            command, capture_output=True, text=True, encoding="utf-8", errors="replace",
            check=False, timeout=30,
        )
    except (OSError, subprocess.SubprocessError):
        return 0, 0.0
    frames = 0
    duration = 0.0
    for line in done.stdout.splitlines():
        key, _, value = line.partition("=")
        if key == "nb_read_frames":
            frames = _to_int(value)
        elif key == "duration":
            duration = _to_float(value)
    return frames, duration


def contact_sheet_indices(frames: int, limit: int) -> list[int]:
    """The frame numbers a contact sheet draws: evenly spaced, first and last always included.

    The count is rounded down to a whole row so the grid has no padding tile, and the last frame is
    always sampled - the fixed `fps=4,tile=4x2` this replaces lost the tail and padded the grid.
    """
    if frames <= 0:
        return []
    count = min(limit, frames)
    if count >= CONTACT_SHEET_COLUMNS:
        count -= count % CONTACT_SHEET_COLUMNS
    if count == 1:
        return [0]
    return [round(index * (frames - 1) / (count - 1)) for index in range(count)]


def render_contact_sheet(
    gif: pathlib.Path, frames: int, target: pathlib.Path
) -> pathlib.Path | None:
    """A tiled PNG sampling the whole animation, or None when there is nothing to tile."""
    binary = shutil.which(FFMPEG)
    indices = contact_sheet_indices(frames, CONTACT_SHEET_SAMPLES)
    if not binary or not indices:
        return None
    columns = min(CONTACT_SHEET_COLUMNS, len(indices))
    rows = math.ceil(len(indices) / columns)
    selector = "+".join(f"eq(n\\,{index})" for index in indices)
    filters = f"select={selector},scale=200:-1:flags=lanczos,tile={columns}x{rows}"
    command = [
        binary, "-y", "-v", "error", "-i", str(gif),
        "-vf", filters, "-frames:v", "1", str(target),
    ]
    try:
        done = subprocess.run(
            command, capture_output=True, text=True, encoding="utf-8", errors="replace",
            check=False, timeout=60,
        )
    except (OSError, subprocess.SubprocessError):
        return None
    if done.returncode != 0:
        return None
    return target if target.is_file() and target.stat().st_size else None


def fetch_media(arguments: argparse.Namespace, root: pathlib.Path) -> str:
    """Save an image or gif under `reports/research/media`, plus a contact sheet for a gif."""
    source = arguments.source[0]
    parsed = urllib.parse.urlparse(source)
    if parsed.scheme in ("http", "https"):
        data, content_type = fetch_binary(source, arguments.timeout)
        extension = sniff_image(data) if media_extension(source, content_type) else ""
        if not extension:
            raise ResearchError(
                f"`{source}` did not answer image bytes (content-type `{content_type}`) - "
                "a bot wall or hotlink page is not a picture"
            )
        fallback = pathlib.PurePosixPath(parsed.path).stem or "media"
    elif parsed.scheme:
        raise ResearchError(
            f"`{parsed.scheme}` is not a source this tool reads - pass an http(s) URL or a local image"
        )
    else:
        written = resolve_local(root, source)
        try:
            data = written.read_bytes()
        except OSError as refusal:
            raise ResearchError(f"cannot read `{written}`: {refusal}") from refusal
        extension = written.suffix.lower()
        if extension not in MEDIA_SUFFIXES or not sniff_image(data):
            raise ResearchError(f"`{written.name}` is not a .png/.jpg/.gif/.webp image")
        extension = ".jpg" if extension == ".jpeg" else extension
        fallback = written.stem or "media"
    directory = (local_directory(root, arguments.out) / "media") if arguments.out else root / MEDIA_DIR
    target = directory / f"{arguments.slug or slugify(fallback)}{extension}"
    if target.exists() and not arguments.force:
        raise ResearchError(
            f"`{display_path(target, root)}` already exists - pass --force to overwrite it, "
            "or --slug to keep both"
        )
    target.parent.mkdir(parents=True, exist_ok=True)
    ensure_gdignore(root)
    target.write_bytes(data)
    lines = [
        f"fetch_research: {target.name}",
        f"  source     {source}",
        f"  saved      {display_path(target, root)}  ({len(data):,} bytes)",
    ]
    next_target = target
    if extension == ".gif":
        frames, duration = probe_gif(target)
        sheet = target.with_name(f"{target.stem}_sheet.png")
        rendered = render_contact_sheet(target, frames, sheet)
        lines.append(f"  frames     {frames}  ({duration:.2f}s)")
        if rendered is not None:
            tiles = len(contact_sheet_indices(frames, CONTACT_SHEET_SAMPLES))
            lines.append(f"  sheet      {display_path(rendered, root)}  ({tiles} tiles)")
            next_target = rendered
        else:
            lines.append("  sheet      (none - install ffmpeg to tile it, or open the gif)")
    lines.append(f"next: view {display_path(next_target, root)} with read_files")
    return "\n".join(lines)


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


def collect(
    source: str, arguments: argparse.Namespace, root: pathlib.Path
) -> tuple[str, str, str, str]:
    """`(title, body, kind, via)` for the requested source, or a `ResearchError` naming the recovery.

    A local transcript wins over the URL whether or not the URL is a YouTube one: the common case
    is a video whose captions the tool cannot reach (an age wall, a consent page, a non-English
    track) and the caller already has the export, so requiring them to strip the URL would be the
    hand-holding this tool exists to remove. `via` records how a page arrived, so a capture that the
    public reader proxy fetched says so in its header instead of reading as a direct fetch.
    """
    if arguments.transcript_file:
        written = resolve_local(root, arguments.transcript_file)
        cues = transcript_cues(read_local(written))
        body = format_transcript(cues)
        if not body.strip():
            raise ResearchError(f"`{written}` carried no transcript text")
        return arguments.title or written.stem, body, "transcript", "local"

    try:
        video_id = youtube_video_id(source)
        parsed = urllib.parse.urlparse(source)
    except ValueError as refusal:
        raise ResearchError(f"`{source}` is not a valid URL: {refusal}") from refusal
    if video_id:
        page_title, body = embed_transcript(video_id, arguments.timeout)
        if not body.strip():
            pulled = transcript_via_ytdlp(video_id, arguments.timeout)
            body = format_transcript(transcript_cues(pulled)) if pulled else ""
        if not body.strip():
            raise ResearchError(f"no transcript came back for that video - {CAPTION_RECOVERY}")
        return arguments.title or page_title or f"YouTube {video_id}", body, "transcript", "direct"

    if parsed.scheme in ("http", "https"):
        allow = not arguments.no_fallback
        if parsed.path.lower().endswith((".json3", ".vtt", ".srt")):
            raw = fetch_url(source, arguments.timeout)
            body = format_transcript(transcript_cues(raw))
            fallback = pathlib.PurePosixPath(parsed.path).stem or parsed.netloc
            return arguments.title or fallback, body, "transcript", "direct"
        fallback = pathlib.PurePosixPath(parsed.path).stem or parsed.netloc
        raw, via = fetch_page(
            source, arguments.timeout, allow_fallback=allow, api_key=jina_api_key(root)
        )
        if via == JINA_VIA:
            title = reader_title(raw)
            body = raw.strip() + "\n"
        else:
            title, body = html_to_markdown(raw, base_url=source)
            if not body.strip() and allow and is_public_http(source):
                try:
                    proxy = fetch_reader(source, arguments.timeout, jina_api_key(root))
                except ResearchError as refusal:
                    raise ResearchError(
                        f"`{source}` produced no readable HTML and the reader proxy also failed: "
                        f"{refusal}"
                    ) from refusal
                title = reader_title(proxy) or title
                body = proxy.strip() + "\n"
                via = JINA_VIA
        if not body.strip():
            raise ResearchError(f"`{source}` produced no readable text - is it a page or a PDF?")
        return arguments.title or title or fallback, body, "page", via
    if parsed.scheme:
        raise ResearchError(
            f"`{parsed.scheme}` is not a source this tool reads - pass an http(s) URL or a local file"
        )

    text = read_local(resolve_local(root, source))
    stem = pathlib.Path(source).stem
    if pathlib.Path(source).suffix.lower() in (".html", ".htm"):
        title, body = html_to_markdown(text)
        return arguments.title or title or stem, body, "page", "local"
    if pathlib.Path(source).suffix.lower() in (".md", ".txt", ".rst"):
        return arguments.title or stem, text, "file", "local"
    return arguments.title or stem, format_transcript(transcript_cues(text)), "transcript", "local"


def digest_report(
    source: str, kind: str, title: str, body: str, saved: str | None, tokens: int
) -> str:
    """The screen a caller reads instead of the capture: what it is, where it landed, what is in it."""
    found, total = headings_of(body, DIGEST_HEADINGS)
    lines = [
        f"fetch_research: {title or 'capture'}",
        f"  source     {source}",
        f"  kind       {kind}",
        f"  images     {count_images(body)}",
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


def preview_text(text: str, limit: int = PREVIEW_CHARS) -> str:
    """One bounded line of plain text: tags dropped, entities decoded, whitespace collapsed."""
    cleaned = " ".join(html.unescape(INLINE_TAG.sub(" ", text)).split())
    if len(cleaned) <= limit:
        return cleaned
    return cleaned[: limit - 3].rstrip() + "..."


def rss_field(block: str, name: str) -> str:
    """The text between the first `<name>...</name>` pair of one RSS item, or ""."""
    match = re.search(rf"<{name}>(.*?)</{name}>", block, re.DOTALL)
    return match.group(1) if match else ""


def parse_search_rss(markup: str) -> list[SearchResult]:
    """`(title, url, snippet)` per `<item>` of an RSS answer, deduped by URL, non-http dropped.

    A bot wall answering HTML is not RSS and reads as zero items rather than an error here: only
    the caller knows the query, so only it can say what a search with no results means.
    """
    results: list[SearchResult] = []
    seen: set[str] = set()
    for block in RSS_ITEM.findall(markup):
        link = html.unescape(rss_field(block, "link")).strip()
        title = preview_text(rss_field(block, "title"))
        if not title or not link.startswith(("http://", "https://")) or link in seen:
            continue
        seen.add(link)
        results.append(SearchResult(title, link, preview_text(rss_field(block, "description"))))
    return results


def parse_jina_search(payload: str) -> list[SearchResult]:
    """`(title, url, snippet)` per entry of a `s.jina.ai` JSON answer, deduped, non-http dropped.

    A payload that is not JSON is a refused call rather than an empty list: the caller falls back to
    Bing on either, and only a refusal carries the reason into the fallback decision.
    """
    try:
        parsed = json.loads(payload)
    except json.JSONDecodeError as refusal:
        raise ResearchError(f"s.jina.ai answered something that is not JSON: {refusal}") from refusal
    entries = parsed.get("data") if isinstance(parsed, dict) else None
    if not isinstance(entries, list):
        return []
    results: list[SearchResult] = []
    seen: set[str] = set()
    for entry in entries:
        if not isinstance(entry, dict):
            continue
        link = str(entry.get("url") or "").strip()
        title = preview_text(str(entry.get("title") or ""))
        if not title or not link.startswith(("http://", "https://")) or link in seen:
            continue
        seen.add(link)
        results.append(SearchResult(title, link, preview_text(str(entry.get("description") or ""))))
    return results


def jina_search(query: str, top: int, timeout: int, key: str) -> list[SearchResult]:
    """Ranked results from `s.jina.ai`; a refusal or an empty list is the caller's cue to fall back."""
    parameters = urllib.parse.urlencode({"q": query})
    headers = {**jina_auth(key), "Accept": "application/json", "X-Respond-With": JINA_NO_CONTENT}
    results = parse_jina_search(fetch_url(f"{JINA_SEARCH}?{parameters}", timeout, headers=headers))
    if not results:
        raise ResearchError(f"s.jina.ai answered no results for `{query}`")
    return results[: max(1, top)]


def search_web(query: str, top: int, timeout: int, key: str = "") -> SearchAnswer:
    """Ranked results: Jina Search when a key is set, Bing RSS when keyless or when Jina refuses."""
    note = ""
    if key:
        try:
            return SearchAnswer(jina_search(query, top, timeout, key), JINA_SEARCH_VIA)
        except ResearchError as refusal:
            note = f"Jina Search failed ({refusal}); answered by Bing RSS"
    parameters = urllib.parse.urlencode({"q": query, "format": SEARCH_FORMAT})
    try:
        results = parse_search_rss(fetch_url(f"{SEARCH_URL}?{parameters}", timeout))
    except ResearchError as refusal:
        raise ResearchError(f"{refusal} ({note})" if note else str(refusal)) from refusal
    if not results:
        message = (
            f"no search results for `{query}` - the endpoint answered a wall or nothing; "
            "rephrase the query, or pass a known URL instead"
        )
        raise ResearchError(f"{message} ({note})" if note else message)
    return SearchAnswer(results[: max(1, top)], BING_VIA, note)


def build_match_pattern(arguments: argparse.Namespace) -> re.Pattern[str] | None:
    """The line filter a digest prints: the `--grep` regex, or `--query` terms matched any-of."""
    if arguments.grep:
        try:
            return re.compile(arguments.grep, re.IGNORECASE)
        except re.error as refusal:
            raise ResearchError(f"--grep is not a valid regex: {refusal}") from refusal
    terms = [re.escape(term) for term in (arguments.query or "").split() if term]
    return re.compile("|".join(terms), re.IGNORECASE) if terms else None


def match_preview(line: str, found: re.Match[str], limit: int) -> str:
    """A bounded body-line preview that keeps the match in view and never HTML-cleans the text."""
    if len(line) <= limit:
        return " ".join(line.split())
    start, end = found.start(), found.end()
    room = max(0, limit - (end - start))
    left = max(0, start - room // 2)
    right = min(len(line), max(end, left + limit))
    left = max(0, right - limit)
    piece = " ".join(line[left:right].split())
    head = "..." if left > 0 else ""
    tail = "..." if right < len(line) else ""
    return f"{head}{piece}{tail}"


def find_matches(
    body: str, pattern: re.Pattern[str], limit: int
) -> tuple[list[tuple[int, str]], int]:
    """`(line number, preview)` for up to `limit` lines matching `pattern`, and the full count."""
    hits: list[tuple[int, str]] = []
    total = 0
    for number, line in enumerate(body.splitlines(), start=1):
        found = pattern.search(line)
        if found is None:
            continue
        total += 1
        if len(hits) < limit:
            hits.append((number, match_preview(line, found, MATCH_PREVIEW_CHARS)))
    return hits, total


def match_lines(
    body: str, pattern: re.Pattern[str], limit: int, line_offset: int = 0,
    full_body: str | None = None,
) -> list[str]:
    """The match block: numbered where the capture puts them, plus how many matches the cut hid."""
    hits, total = find_matches(body, pattern, limit)
    lines = [f"  matches    {len(hits)} of {total}"]
    for line_number, text in hits:
        lines.append(f"    L{line_number + line_offset}: {text}")
    hidden = 0 if full_body is None else find_matches(full_body, pattern, limit)[1] - total
    if hidden > 0:
        lines.append(f"  note       {hidden} more match(es) lie past --max-chars - raise it to capture them")
    return lines


def print_matches(
    body: str, pattern: re.Pattern[str], limit: int, line_offset: int = 0,
    full_body: str | None = None,
) -> None:
    """The single-source digest's match block, in the same shape a batch prints."""
    for line in match_lines(body, pattern, limit, line_offset, full_body):
        print(line)


def collect_safely(source: str, arguments: argparse.Namespace, root: pathlib.Path) -> SourceOutcome:
    """One source's outcome: the fetched body, or the refusal recorded against that URL."""
    try:
        title, body, kind, via = collect(source, arguments, root)
    except ResearchError as refusal:
        return SourceOutcome(source=source, error=str(refusal))
    except ValueError as refusal:
        return SourceOutcome(source=source, error=f"could not read `{source}`: {refusal}")
    return SourceOutcome(source=source, title=title, body=body, kind=kind, via=via)


def collect_many(
    sources: list[str], arguments: argparse.Namespace, root: pathlib.Path
) -> list[SourceOutcome]:
    """Fetch every source concurrently, keeping input order; one refusal never aborts the batch."""
    workers = max(1, min(arguments.workers, len(sources), MAX_WORKERS))
    if workers <= 1:
        return [collect_safely(source, arguments, root) for source in sources]

    def fetch_one(source: str) -> SourceOutcome:
        return collect_safely(source, arguments, root)

    with concurrent.futures.ThreadPoolExecutor(max_workers=workers) as pool:
        return list(pool.map(fetch_one, sources))


def free_target(
    directory: pathlib.Path, slug: str, reserved: set[pathlib.Path] | None = None
) -> pathlib.Path:
    """A batch capture path that cannot overwrite an earlier one: `slug.md`, `slug-2.md`, ..."""
    taken = reserved or set()
    target = directory / f"{slug}.md"
    counter = 2
    while target.exists() or target in taken:
        target = directory / f"{slug}-{counter}.md"
        counter += 1
    return target


def capture_source(path: pathlib.Path) -> str:
    """The `source:` line an existing capture names, or "" when the file is not a capture."""
    try:
        with path.open(encoding="utf-8", errors="replace") as handle:
            for index, line in enumerate(handle):
                if index >= 16:
                    break
                if line.startswith("source: "):
                    return line[len("source: "):].strip()
    except OSError:
        return ""
    return ""


def forced_target(
    directory: pathlib.Path, slug: str, source: str, reserved: set[pathlib.Path],
) -> pathlib.Path:
    """Where a --force batch writes a source: its own capture, never another source's."""
    target = directory / f"{slug}.md"
    counter = 2
    while target in reserved or (target.exists() and capture_source(target) != source):
        target = directory / f"{slug}-{counter}.md"
        counter += 1
    return target


def source_lines(
    index: int, total: int, outcome: SourceOutcome, body: str, saved: str | None,
    match_block: list[str],
) -> list[str]:
    """One bounded block of a batch report: provenance, headings, and the lines a filter matched."""
    lines = [f"[{index}/{total}] {outcome.title or outcome.source}"]
    lines.append(f"  source     {outcome.source}")
    lines.append(f"  kind       {outcome.kind}  via {outcome.via}")
    if saved is None:
        lines.append("  capture    (not written - --digest-only)")
    else:
        lines.append(f"  capture    {saved}  ({len(body):,} chars, ~{len(body) // 4:,} tokens)")
    found, headings = headings_of(body, BATCH_HEADINGS)
    lines.append(f"  headings   {headings}")
    for number, heading in enumerate(found, start=1):
        lines.append(f"    {number}. {heading}")
    lines.extend(match_block)
    return lines


def batch_next_line(ok: int, saved_any: bool) -> str:
    """The one line that says where a batch report leads next."""
    if ok == 0:
        return "next: read the error lines above, or try one URL with --digest-only"
    if saved_any:
        return "next: read a capture path above with a line range, or add --grep to narrow the matches"
    return "next: re-run without --digest-only to keep captures, or pass one URL with --show"


def validate_arguments(arguments: argparse.Namespace) -> None:
    """Refuse bad flag combinations and malformed filters before a single request is spent."""
    sources = list(arguments.source)
    query_mode = arguments.search is not None or arguments.research is not None
    if query_mode and sources:
        raise ResearchError("--search/--research take a query instead of source arguments")
    if not query_mode and not sources:
        raise ResearchError("pass a source URL, or --search/--research with a query")
    query = arguments.search if arguments.search is not None else arguments.research
    if query is not None and not query.strip():
        raise ResearchError("--search/--research needs a non-empty query")
    if arguments.search is not None and (arguments.grep or arguments.query):
        raise ResearchError("--search lists results only - use --research to filter fetched pages")
    if arguments.grep and arguments.query:
        raise ResearchError("pass --grep or --query, not both")
    if arguments.grep is not None and not arguments.grep.strip():
        raise ResearchError("--grep needs a non-empty pattern")
    if arguments.query is not None and not arguments.query.strip():
        raise ResearchError("--query needs at least one non-empty term")
    build_match_pattern(arguments)
    if len(sources) > 1 or query_mode:
        for attribute, flag in SINGLE_ONLY_FLAGS:
            if getattr(arguments, attribute):
                raise ResearchError(f"{flag} applies to one source - pass a single URL or drop it")
    for option, value in (
        ("--top", arguments.top), ("--workers", arguments.workers), ("--max-matches", arguments.max_matches),
    ):
        if value < 1:
            raise ResearchError(f"{option} must be at least 1")


def build_parser() -> argparse.ArgumentParser:
    """The command line: one source, and the budgets a bounded capture needs."""
    parser = argparse.ArgumentParser(
        description="Capture external research (a page or a talk) as bounded Markdown."
    )
    parser.add_argument(
        "source",
        nargs="*",
        help="One or more http(s) URLs or local .html/.md/.json3/.vtt/.srt/.txt files; "
        "several URLs are fetched in parallel.",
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
    parser.add_argument(
        "--no-fallback",
        action="store_true",
        help="Never route a blocked page through the public reader proxy.",
    )
    parser.add_argument(
        "--fetch-media",
        action="store_true",
        help="Treat the source as an image/gif and save it under reports/research/media.",
    )
    modes = parser.add_mutually_exclusive_group()
    modes.add_argument(
        "--search",
        metavar="QUERY",
        default=None,
        help="Search the web and print the top results without writing anything.",
    )
    modes.add_argument(
        "--research",
        metavar="QUERY",
        default=None,
        help="Search, then fetch the top --top results in parallel and print one digest.",
    )
    parser.add_argument(
        "--top",
        type=int,
        default=DEFAULT_TOP_RESULTS,
        help=f"Search results to use (default {DEFAULT_TOP_RESULTS}; Bing answers at most 10).",
    )
    parser.add_argument(
        "--workers",
        type=int,
        default=DEFAULT_WORKERS,
        help=f"Parallel fetches for a batch (default {DEFAULT_WORKERS}, max {MAX_WORKERS}).",
    )
    parser.add_argument(
        "--grep",
        default=None,
        help="Regex: print only the body lines that match, with line numbers.",
    )
    parser.add_argument(
        "--query",
        default=None,
        help="Plain terms: print body lines matching any term, case-insensitive.",
    )
    parser.add_argument(
        "--max-matches",
        type=int,
        default=DEFAULT_MAX_MATCHES,
        help=f"Matched lines printed per source (default {DEFAULT_MAX_MATCHES}).",
    )
    return parser


def run_search(arguments: argparse.Namespace, root: pathlib.Path) -> int:
    """`--search`: a ranked, read-only list a caller can pick a URL from."""
    answer = search_web(arguments.search, arguments.top, arguments.timeout, jina_api_key(root))
    lines = [
        f'fetch_research: search "{arguments.search}"',
        f"  results    {len(answer.results)}",
        f"  via        {answer.via}",
    ]
    if answer.note:
        lines.append(f"  note       {answer.note}")
    for index, result in enumerate(answer.results, start=1):
        lines.append(f"  {index}. {result.title}")
        lines.append(f"     {result.url}")
        if result.snippet:
            lines.append(f"     {result.snippet}")
    lines.append(
        f'next: pass one of those URLs to fetch_research, or run --research "{arguments.search}" '
        "--digest-only"
    )
    print("\n".join(lines))
    return 0


def run_single(source: str, arguments: argparse.Namespace, root: pathlib.Path) -> int:
    """One source: the capture/digest path, with the optional match block before `next:`."""
    pattern = build_match_pattern(arguments)
    title, full_body, kind, via = collect(source, arguments, root)
    body, truncated = truncate(full_body, max(1, arguments.max_chars))
    saved: str | None = None
    line_offset: int = 0
    match_body: str = full_body
    if not arguments.digest_only:
        target = local_directory(root, arguments.out) / (
            (arguments.slug or slugify(title or source)) + ".md"
        )
        if target.exists() and not arguments.force:
            print(
                f"fetch_research: `{display_path(target, root)}` already exists - pass --force to "
                "overwrite it, or --slug to keep both",
                file=sys.stderr,
            )
            return 2
        prefix = capture_prefix(source, kind, title, body, truncated, via)
        write_capture(root, target, prefix + body)
        line_offset = prefix.count("\n")
        match_body = body
        saved = display_path(target, root)
    print(digest_report(source, kind, title, body, saved, len(body) // 4))
    if pattern is not None:
        print_matches(match_body, pattern, arguments.max_matches, line_offset, full_body)
    if arguments.show:
        print("")
        print(body)
    print(next_line(saved))
    return 0


def run_many(
    sources: list[str], arguments: argparse.Namespace, root: pathlib.Path,
    header: list[str] | None = None,
) -> int:
    """Many sources: parallel fetch, one bounded block each, a summary and a real exit code."""
    pattern = build_match_pattern(arguments)
    outcomes = collect_many(sources, arguments, root)
    directory = local_directory(root, arguments.out)
    lines = list(header or [f"fetch_research: {len(sources)} sources"])
    ok = 0
    saved_any = False
    written: set[pathlib.Path] = set()
    for index, outcome in enumerate(outcomes, start=1):
        if outcome.error:
            lines.append(f"[{index}/{len(outcomes)}] {outcome.source}")
            lines.append(f"  error      {outcome.error}")
            continue
        ok += 1
        body, truncated = truncate(outcome.body, max(1, arguments.max_chars))
        saved: str | None = None
        line_offset: int = 0
        match_body: str = outcome.body
        if not arguments.digest_only:
            slug = slugify(outcome.title or outcome.source)
            target = directory / f"{slug}.md"
            if arguments.force:
                target = forced_target(directory, slug, outcome.source, written)
            else:
                target = free_target(directory, slug, written)
            prefix = capture_prefix(
                outcome.source, outcome.kind, outcome.title, body, truncated, outcome.via
            )
            write_capture(root, target, prefix + body)
            written.add(target)
            line_offset = prefix.count("\n")
            match_body = body
            saved = display_path(target, root)
            saved_any = True
        match_block: list[str] = []
        if pattern is not None:
            match_block = match_lines(
                match_body, pattern, arguments.max_matches, line_offset, outcome.body
            )
        lines.extend(source_lines(index, len(outcomes), outcome, body, saved, match_block))
    lines.append(f"  sources    {ok} ok, {len(outcomes) - ok} failed")
    lines.append(batch_next_line(ok, saved_any))
    print("\n".join(lines))
    return 0 if ok else 2


def run_research(arguments: argparse.Namespace, root: pathlib.Path) -> int:
    """`--research`: search, then fetch and digest the top hits in one bounded call."""
    answer = search_web(arguments.research, arguments.top, arguments.timeout, jina_api_key(root))
    header = [
        f'fetch_research: research "{arguments.research}"',
        f"  results    {len(answer.results)}",
        f"  via        {answer.via}",
    ]
    if answer.note:
        header.append(f"  note       {answer.note}")
    return run_many([result.url for result in answer.results], arguments, root, header)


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
        validate_arguments(arguments)
        if arguments.fetch_media:
            print(fetch_media(arguments, root))
            return 0
        if arguments.search is not None:
            return run_search(arguments, root)
        if arguments.research is not None:
            return run_research(arguments, root)
        if len(arguments.source) == 1:
            return run_single(arguments.source[0], arguments, root)
        return run_many(list(arguments.source), arguments, root)
    except ResearchError as refusal:
        print(f"fetch_research: {refusal}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))

