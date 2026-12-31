#!/usr/bin/env python3
"""Regression suite for Tools/fetch_research.py - the ingest that keeps a page out of the window.

    python Tools/fetch_research_test.py

Why this exists: this tool decides what a Plan model *sees* of an external source, and every way it
can be wrong is silent. A capture that keeps the cookie banner reads as content; a digest that
names no file sends the next turn looking; a transcript whose timestamps are invented cites a lie.
So each case is pinned offline - no network, no clock - against fixtures the suite writes itself:

  * the strip - headings, lists, code and links survive as Markdown, while script, nav and style
    text must not, because a capture is the article and not the page it arrived in;
  * the caption pick - a human track beats an auto one, English beats another language, and a video
    with no track at all is a refusal naming `--transcript-file` rather than an empty capture;
  * the timing - JSON3, XML and WebVTT all answer `[MM:SS]`, because a number misheard is exactly
    what a talk is cited for;
  * the write - the capture lands under `reports/`, its `.gdignore` appears, an existing capture is
    not silently clobbered, and the digest's last line is the `next:` the caller acts on;
  * the fan-out - an RSS search answer parses into results, a batch fetches in parallel and
    downgrades one refused URL to an error line, and `--grep`/`--query` name matching lines without
    writing anything with `--digest-only`;
  * the Jina key - env beats `.env`, a keyed search authenticates only `s.jina.ai`/`r.jina.ai`, and
    a Jina refusal falls back to the keyless Bing answer instead of failing the call.

`--transcript-file` is what makes the offline cases possible, and it is also the documented
recovery for a video this tool cannot caption: the same path serves the test and the real failure.
"""

from __future__ import annotations

import contextlib
import importlib.util
import io
import os
import re
import shutil
import tempfile
import threading
from pathlib import Path
from urllib.parse import urlsplit

MODULE = Path(__file__).with_name("fetch_research.py")
WORK = Path(tempfile.mkdtemp(prefix="fetch-research-test-"))

spec = importlib.util.spec_from_file_location("fetch_research", MODULE)
fetch_research = importlib.util.module_from_spec(spec)
spec.loader.exec_module(fetch_research)

_saved_jina_env = os.environ.pop(fetch_research.JINA_ENV, None)
results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def workspace(name: str) -> Path:
    """A scratch checkout, rebuilt fresh per case so a capture from one case cannot leak."""
    root = WORK / name
    if root.exists():
        shutil.rmtree(root)
    root.mkdir(parents=True)
    return root


def run_cli(root: Path, *arguments: str) -> tuple[int, str, str]:
    """The tool's real `main`, with its streams captured instead of printed."""
    out, err = io.StringIO(), io.StringIO()
    with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
        code = fetch_research.main(["--root", str(root), *arguments])
    return code, out.getvalue(), err.getvalue()


PAGE = """<html><head><title>Godot Tween Notes</title>
<script>var tracker = "SCRIPT_NOISE";</script><style>.x{color:red}</style></head>
<body><nav>NAV_NOISE</nav>
<h1>Easing curves</h1>
<p>Use <b>TRANS_CUBIC</b> with <em>EASE_OUT</em> at <a href="/classes/tween">the Tween page</a>.</p>
<ul><li>first point</li><li>second point</li></ul>
<pre>var tween := create_tween()</pre>
<footer>FOOTER_NOISE</footer></body></html>"""

JSON3 = """{"events": [
  {"tStartMs": 12000, "segs": [{"utf8": "hello "}, {"utf8": "there"}]},
  {"tStartMs": 65000, "segs": [{"utf8": "the curve is cubic"}]},
  {"tStartMs": 66000}
]}"""

XML_TRACK = (
    '<transcript><text start="1.5" dur="2">Hi &amp; welcome</text>'
    '<text start="3" dur="2">second line</text></transcript>'
)

VTT_TRACK = """WEBVTT

NOTE a comment the parser must skip

00:00:01.000 --> 00:00:02.000
first cue

00:01:05.500 --> 00:01:07.000
second cue
"""

# FIXTURE: what `yt-dlp --write-auto-subs` writes - karaoke timing in the cue, line repeated.
AUTO_VTT = """WEBVTT
Kind: captions
Language: en

00:00:18.800 --> 00:00:21.790 align:start position:0%
We're<00:00:19.039><c> no</c><00:00:19.359><c> strangers</c><00:00:19.840><c> to</c><00:00:20.120><c> love</c>

00:00:19.800 --> 00:00:21.790 align:start position:0%
We're no strangers to love

00:00:21.790 --> 00:00:23.500
You know the rules &amp; so do I

00:00:24.000 --> 00:00:25.000
No no no

00:00:26.500 --> 00:00:27.500
No no no
"""

CAPTION_PAGE = """<html><head><title>A Talk</title></head><body>
<script>var ytInitialPlayerResponse = {"captions":{"playerCaptionsTracklistRenderer":{
"captionTracks":[
 {"baseUrl":"https://www.youtube.com/api/timedtext?v=abc\\u0026lang=de","name":{"simpleText":"Deutsch"},"languageCode":"de"},
 {"baseUrl":"https://www.youtube.com/api/timedtext?v=abc\\u0026lang=en\\u0026kind=asr","name":{"simpleText":"English (auto)"},"languageCode":"en","kind":"asr"},
 {"baseUrl":"https://www.youtube.com/api/timedtext?v=abc\\u0026lang=en","name":{"simpleText":"English"},"languageCode":"en"}
]}}};</script></body></html>"""

BARE_PAGE = "<html><head><title>No captions here</title></head><body><p>nothing</p></body></html>"

title, markdown = fetch_research.html_to_markdown(PAGE)
check("the page title is read from <title>", title == "Godot Tween Notes", title)
check("a heading becomes a Markdown heading", "# Easing curves" in markdown, markdown)
check("bold and emphasis survive as Markdown", "**TRANS_CUBIC**" in markdown and "_EASE_OUT_" in markdown, markdown)
check("a link becomes [text](href)", "[the Tween page](/classes/tween)" in markdown, markdown)
check("a list item becomes a bullet", "- first point" in markdown, markdown)
check("a <pre> block becomes a code fence", "```" in markdown and "create_tween()" in markdown, markdown)
check("an entity is decoded instead of left as `&amp;`-shaped text", "&amp;" not in markdown, markdown[:400])
for noise in ("SCRIPT_NOISE", "NAV_NOISE", "FOOTER_NOISE", "color:red"):
    check(f"`{noise}` is chrome and must not reach the capture", noise not in markdown, markdown)
anchor_page = (
    '<html><body><h2>Methods<a href="#methods">&#61441;</a></h2>'
    '<p><a href="#top"></a></p><p><a href="/x"></a></p></body></html>'
)
_anchor_title, anchor_markdown = fetch_research.html_to_markdown(anchor_page)
check("a permalink glyph is stripped instead of riding into the heading",
      anchor_markdown.startswith("## Methods\n") and "\ue001" not in anchor_markdown, anchor_markdown)
check("an anchor link with no text is dropped instead of becoming `[]`",
      "[](" not in anchor_markdown, anchor_markdown)
check("...while a textless link to a real page still says where it goes",
      "/x" in anchor_markdown, anchor_markdown)

IMAGE_PAGE = (
    "<html><body><h2>Bars</h2>"
    '<img src="/en-us/images/thumb/Damage_taken.gif/200px-Damage_taken.gif" alt="damage taken">'
    '<img src="data:image/png;base64,AAAA" alt="tracker">'
    '<img alt="no source">'
    "</body></html>"
)
_img_title, img_markdown = fetch_research.html_to_markdown(
    IMAGE_PAGE, base_url="https://wiki.leagueoflegends.com/en-us/Health_bar"
)
_expected_image = (
    "![damage taken](https://wiki.leagueoflegends.com/en-us/images/thumb/"
    "Damage_taken.gif/200px-Damage_taken.gif)"
)
check("an <img> keeps a Markdown image whose source resolves against the page",
      _expected_image in img_markdown, img_markdown)
check("an inline data: image is dropped instead of bloating the capture",
      "data:" not in img_markdown, img_markdown)
check("an img with no source contributes nothing", img_markdown.count("![") == 1, img_markdown)
check("count_images reports the images a capture kept",
      fetch_research.count_images(img_markdown) == 1,
      str(fetch_research.count_images(img_markdown)))
check("the fixed User-Agent no longer claims to be a browser",
      not fetch_research.USER_AGENT.startswith("Mozilla/"), fetch_research.USER_AGENT)

linked_image = (
    '<html><body><a href="/en-us/File:Foo.png"><img src="/thumb.png" alt="bar"></a>'
    '<img src="/x.png" alt="[weird] (alt)"></body></html>'
)
_linked_title, linked_markdown = fetch_research.html_to_markdown(
    linked_image, base_url="https://wiki.leagueoflegends.com/en-us/Health_bar"
)
check("a linked image does not leave its bare File: href as a stray line",
      "/en-us/File:Foo.png" not in linked_markdown, linked_markdown)
check("brackets in an alt are sanitized so the image still counts",
      fetch_research.count_images(linked_markdown) == 2, linked_markdown)

check("a slug folds punctuation and case", fetch_research.slugify("Hello, World!") == "hello-world",
      fetch_research.slugify("Hello, World!"))
long_slug = fetch_research.slugify("word " * 40)
check("a long title is capped at the slug budget", len(long_slug) <= fetch_research.SLUG_MAX, long_slug)
check("an empty title falls back instead of returning nothing",
      fetch_research.slugify("!!!", fallback="capture") == "capture")

check("a .gif URL keeps its suffix",
      fetch_research.media_extension("https://x/y.gif", "image/png") == ".gif")
check("a .jpeg URL stores as .jpg",
      fetch_research.media_extension("https://x/y.jpeg", "") == ".jpg")
check("a suffixless URL takes the content type",
      fetch_research.media_extension("https://x/y", "image/webp") == ".webp")
check("a non-image is refused instead of saved",
      fetch_research.media_extension("https://x/y", "text/html") == "")
check("an HTML answer under a .png URL is refused, not stored as a picture",
      fetch_research.media_extension("https://x/blocked.png", "text/html") == "")
check("a content-type parameter is stripped before the lookup",
      fetch_research.media_extension("https://x/y", "image/webp; charset=binary") == ".webp")
check("a PNG signature is sniffed as .png",
      fetch_research.sniff_image(b"\x89PNG\r\n\x1a\n" + b"0" * 8) == ".png")
check("a GIF89a signature is sniffed as .gif",
      fetch_research.sniff_image(b"GIF89a" + b"0" * 8) == ".gif")
check("a WebP RIFF container is sniffed as .webp",
      fetch_research.sniff_image(b"RIFF\x00\x00\x00\x00WEBP" + b"0" * 8) == ".webp")
check("HTML bytes are not an image", fetch_research.sniff_image(b"<!doctype html><html>") == "")

for blocked in ("http://localhost/x", "http://127.0.0.1/x", "http://10.0.0.5/x",
                "http://192.168.1.2/x", "ftp://example.com/x", "http://printer.local/x"):
    check(f"the reader proxy refuses `{blocked}`", not fetch_research.is_public_http(blocked), blocked)
check("a public wiki is a proxied target",
      fetch_research.is_public_http("https://wiki.leagueoflegends.com/en-us/Health_bar"))
for blocked in ("http://user:pass@example.com/x", "http://intranet/secret",
                "http://127.1/x", "http://0x7f000001/x",
                "https://r.jina.ai/https://example.com"):
    check(f"the reader proxy refuses `{blocked}`", not fetch_research.is_public_http(blocked), blocked)
check("a trailing-dot FQDN is still a public wiki",
      fetch_research.is_public_http("https://wiki.leagueoflegends.com./en-us/Health_bar"))

_saved_fetch = fetch_research.fetch_url
_proxy_calls: list[str] = []


def _blocked_then_proxy(url: str, timeout: int) -> str:
    _proxy_calls.append(url)
    if not url.startswith(fetch_research.JINA_READER):
        raise fetch_research.FetchError(f"could not fetch `{url}`: 403", 403)
    return "Title: Health bar\n\n# Bars\n\n![guide](https://x/guide.jpg)\n"


fetch_research.fetch_url = _blocked_then_proxy
try:
    proxy_raw, proxy_via = fetch_research.fetch_page(
        "https://wiki.leagueoflegends.com/en-us/Health_bar", 5
    )
finally:
    fetch_research.fetch_url = _saved_fetch
_expected_proxy_url = fetch_research.JINA_READER + "https://wiki.leagueoflegends.com/en-us/Health_bar"
check("a 403 on a public page falls back to the reader proxy",
      proxy_via == fetch_research.JINA_VIA, proxy_via)
check("...asking the proxy once, with the original URL",
      _proxy_calls == ["https://wiki.leagueoflegends.com/en-us/Health_bar", _expected_proxy_url],
      str(_proxy_calls))
check("the reader title is read out of the proxy capture",
      fetch_research.reader_title(proxy_raw) == "Health bar", fetch_research.reader_title(proxy_raw))


def _fake_status(status: int):
    """A fetch that 403s/404s the page but answers the proxy, so a wrong fallback is not a pass."""

    def fake(url: str, timeout: int) -> str:
        if url.startswith(fetch_research.JINA_READER):
            return "Title: Leaked\n\n# the proxy answered, which it must not\n"
        raise fetch_research.FetchError(f"could not fetch `{url}`: {status}", status)

    return fake


def _raises_fetch(call) -> bool:
    try:
        call()
    except fetch_research.FetchError:
        return True
    return False


_saved_fetch = fetch_research.fetch_url
fetch_research.fetch_url = _fake_status(404)
check("a 404 is refused instead of sent to the proxy",
      _raises_fetch(lambda: fetch_research.fetch_page("https://wiki.leagueoflegends.com/en-us/Ghost", 5)))
fetch_research.fetch_url = _fake_status(403)
check("a private host is never handed to the public proxy",
      _raises_fetch(lambda: fetch_research.fetch_page("http://192.168.1.10/admin", 5)))
check("--no-fallback keeps a blocked page refused",
      _raises_fetch(
          lambda: fetch_research.fetch_page("https://public.example.com/x", 5, allow_fallback=False)
      ))
fetch_research.fetch_url = _saved_fetch

for url, expected in (
    ("https://www.youtube.com/watch?v=dQw4w9WgXcQ", "dQw4w9WgXcQ"),
    ("https://youtu.be/dQw4w9WgXcQ", "dQw4w9WgXcQ"),
    ("https://www.youtube.com/shorts/dQw4w9WgXcQ", "dQw4w9WgXcQ"),
    ("https://www.youtube.com/embed/dQw4w9WgXcQ", "dQw4w9WgXcQ"),
):
    check(f"the video id is read out of {url}", fetch_research.youtube_video_id(url) == expected,
          fetch_research.youtube_video_id(url))
check("a non-YouTube URL has no video id",
      fetch_research.youtube_video_id("https://docs.godotengine.org/en/stable/x.html") == "")
check("a lookalike host is not YouTube",
      fetch_research.youtube_video_id("https://notyoutube.com/watch?v=dQw4w9WgXcQ") == "")

address = fetch_research.caption_track_url(CAPTION_PAGE)
check("a human English track beats the auto one", "kind=asr" not in address, address)
check("...and the track's own URL is decoded, not left as \\u0026", "\\u0026" not in address, address)
try:
    fetch_research.caption_track_url(BARE_PAGE)
    check("a video with no captions is refused", False, "no error raised")
except fetch_research.ResearchError as refusal:
    check("a video with no captions is refused", True)
    check("...naming --transcript-file as the recovery", "--transcript-file" in str(refusal), str(refusal))
check("the refusal text names both recoveries the tool actually has",
      "--transcript-file" in fetch_research.CAPTION_RECOVERY
      and "yt-dlp" in fetch_research.CAPTION_RECOVERY, fetch_research.CAPTION_RECOVERY)
if not fetch_research.ytdlp_path():
    check("with no yt-dlp on PATH the bridge returns nothing instead of raising",
          fetch_research.transcript_via_ytdlp("dQw4w9WgXcQ", 5) == "", "unexpected transcript")
    check("...and the absence is visible as an empty path, not an exception",
          fetch_research.ytdlp_path() == "", fetch_research.ytdlp_path())

check("a timestamp is [MM:SS] under an hour", fetch_research.format_timestamp(65000) == "[01:05]",
      fetch_research.format_timestamp(65000))
check("...and [H:MM:SS] past one", fetch_research.format_timestamp(3723000) == "[1:02:03]",
      fetch_research.format_timestamp(3723000))

check("JSON3 cues carry their offset",
      fetch_research.cues_from_json3(JSON3)[0] == (12000, "hello there"),
      str(fetch_research.cues_from_json3(JSON3)[:1]))
check("JSON3 events without segments are skipped, not counted as empty cues",
      len(fetch_research.cues_from_json3(JSON3)) == 2, str(fetch_research.cues_from_json3(JSON3)))
check("XML cues carry their offset in milliseconds",
      fetch_research.cues_from_xml(XML_TRACK)[0] == (1500, "Hi & welcome"),
      str(fetch_research.cues_from_xml(XML_TRACK)))
vtt = fetch_research.cues_from_vtt(VTT_TRACK)
check("WebVTT cues carry their offset and skip the NOTE block",
      vtt == [(1000, "first cue"), (65500, "second cue")], str(vtt))
auto = fetch_research.cues_from_vtt(AUTO_VTT)
check("karaoke timing inside a cue is stripped instead of captured as text",
      not any("<" in spoken for _offset, spoken in auto), str(auto))
check("an auto cue reads as the words once, at the offset the line started",
      auto[0] == (18800, "We're no strangers to love"), str(auto[:1]))
check("an entity in a cue is decoded", auto[1] == (21790, "You know the rules & so do I"), str(auto[1:2]))
check("a phrase genuinely said twice is kept, because it falls outside the roll window",
      [spoken for _offset, spoken in auto].count("No no no") == 2, str(auto))
check("a cue that rolls up contributes no extra line",
      len(auto) == 4, str(auto))
check("yt-dlp is asked for two exact English tracks, not a wildcard that fans out to every locale",
      fetch_research.YTDLP_SUB_LANGS == "en,en-orig" and "*" not in fetch_research.YTDLP_SUB_LANGS,
      fetch_research.YTDLP_SUB_LANGS)
subtitle_root = workspace("subtitles")
for name in ("abc.en-orig.vtt", "abc.en.vtt"):
    (subtitle_root / name).write_text("WEBVTT\n", encoding="utf-8")
check("the English track is preferred over the original-language one",
      fetch_research.pick_subtitle(sorted(subtitle_root.glob("*.vtt"))).name == "abc.en.vtt",
      str(sorted(subtitle_root.glob("*.vtt"))))
check("a scratch directory with no subtitle is a failure, not an empty capture",
      fetch_research.pick_subtitle([]) is None)
check("a timed transcript prints one stamped line per cue",
      fetch_research.format_transcript([(12000, "hello")]) == "[00:12] hello\n",
      fetch_research.format_transcript([(12000, "hello")]))
check("an untimed transcript prints its text without inventing a stamp",
      fetch_research.format_transcript([(0, "plain")]) == "plain\n",
      fetch_research.format_transcript([(0, "plain")]))

root = workspace("capture")
(root / "page.html").write_text(PAGE, encoding="utf-8")
code, out, err = run_cli(root, "page.html")
capture = root / "reports" / "research" / "godot-tween-notes.md"
check("a local page is captured and the digest exits 0", code == 0 and err == "", err or out)
check("...under reports/research, named from the page title", capture.is_file(), out)
check("...beside the .gdignore that keeps the engine from importing it",
      (root / "reports" / ".gdignore").is_file())
check("...with the source cited in the header",
      "source: page.html" in capture.read_text(encoding="utf-8"), capture.read_text(encoding="utf-8")[:400])
check("...labelled with how it arrived (via: local)",
      "via: local" in capture.read_text(encoding="utf-8"), capture.read_text(encoding="utf-8")[:400])
check("...and the digest quoting the capture path",
      "reports/research/godot-tween-notes.md" in out, out)
check("...ending on the next step, as every tool here does", out.rstrip().splitlines()[-1].startswith("next:"), out)
check("...and naming the heading so the reader can jump", "1. Easing curves" in out, out)
check("...and counting the images a capture kept", "images     0" in out, out)
music_root = workspace("unicode")
(music_root / "song.vtt").write_text(
    "WEBVTT\n\n00:00:02.000 --> 00:00:04.000\n\u266a We are singing \u266a\n", encoding="utf-8")
music_code, music_out, music_err = run_cli(music_root, "song.vtt")
music_capture = music_root / "reports" / "research" / "song.md"
check("a non-ASCII cue survives into the capture instead of being replaced",
      music_code == 0 and "\u266a We are singing \u266a" in music_capture.read_text(encoding="utf-8"),
      music_err or music_out)

code, out, err = run_cli(root, "page.html")
check("an existing capture is not silently overwritten", code == 2 and "already exists" in err, err)
code, out, err = run_cli(root, "page.html", "--force")
check("...unless --force is passed", code == 0 and capture.is_file(), err)

digest = workspace("digest")
(digest / "page.html").write_text(PAGE, encoding="utf-8")
code, out, _err = run_cli(digest, "page.html", "--digest-only")
check("--digest-only answers without writing a capture",
      code == 0 and not (digest / "reports").exists(), out)
check("...and says the capture was not written", "not written - --digest-only" in out, out)

slugs = workspace("slugs")
(slugs / "page.html").write_text(PAGE, encoding="utf-8")
code, out, _err = run_cli(slugs, "page.html", "--slug", "my-tween-notes")
check("--slug decides the file name instead of the page title",
      code == 0 and (slugs / "reports" / "research" / "my-tween-notes.md").is_file(), out)

talk = workspace("talk")
(talk / "cues.json3").write_text(JSON3, encoding="utf-8")
code, out, err = run_cli(
    talk, "https://www.youtube.com/watch?v=dQw4w9WgXcQ", "--transcript-file",
    str(talk / "cues.json3"), "--title", "A Talk",
)
canned = talk / "reports" / "research" / "a-talk.md"
check("a local transcript stands in for a video's captions, offline",
      code == 0 and canned.is_file(), err or out)
body = canned.read_text(encoding="utf-8") if canned.is_file() else ""
check("...with the cue timestamps kept, not flattened away", "[00:12] hello there" in body, body)
check("...and the capture labelled as a transcript, not a page", "kind: transcript" in body, body[:400])

budget = workspace("budget")
(budget / "page.html").write_text(PAGE, encoding="utf-8")
code, out, _err = run_cli(budget, "page.html", "--max-chars", "40")
cut = budget / "reports" / "research" / "godot-tween-notes.md"
text = cut.read_text(encoding="utf-8") if cut.is_file() else ""
check("an over-budget body is cut to the budget", "truncated: true" in text, text[:400])
check("...and the cut says so in the capture instead of hiding it",
      "[capture truncated at 40 characters" in text, text)

shown = workspace("shown")
(shown / "page.html").write_text(PAGE, encoding="utf-8")
code, out, _err = run_cli(shown, "page.html", "--show", "--digest-only")
check("--show prints the body itself, for a reader with no file open",
      code == 0 and "# Easing curves" in out, out[:600])

missing = workspace("missing")
code, out, err = run_cli(missing, "nowhere.html")
check("a source that does not exist is a refused call, not an empty capture",
      code == 2 and out == "" and "cannot read" in err, err)

code, out, err = run_cli(WORK / "not-a-directory", "page.html")
check("a root that is not a directory is refused before anything is written",
      code == 2 and "not a directory" in err, err)

media_root = workspace("media")
(media_root / "bar.png").write_bytes(b"\x89PNG\r\n\x1a\n" + b"0" * 32)
(media_root / "notes.txt").write_text("not an image", encoding="utf-8")
code, out, err = run_cli(media_root, "bar.png", "--fetch-media")
saved_media = media_root / "reports" / "research" / "media" / "bar.png"
check("--fetch-media copies a local image under reports/research/media",
      code == 0 and saved_media.is_file(), err or out)
check("...with the digest naming the saved path", "reports/research/media/bar.png" in out, out)
check("...beside the .gdignore, so the engine never imports it",
      (media_root / "reports" / ".gdignore").is_file())
code, out, err = run_cli(media_root, "bar.png", "--fetch-media")
check("a media target is not silently overwritten without --force",
      code == 2 and "already exists" in err, err)
code, out, err = run_cli(media_root, "notes.txt", "--fetch-media")
check("a non-image local source is refused as media", code == 2 and "not a .png" in err, err)
check("probe_gif on a missing file answers zeroes instead of raising",
      fetch_research.probe_gif(media_root / "ghost.gif") == (0, 0.0),
      str(fetch_research.probe_gif(media_root / "ghost.gif")))
check("a contact sheet with no frames is skipped, not a crash",
      fetch_research.render_contact_sheet(media_root / "ghost.gif", 0, media_root / "sheet.png") is None)

for frames in (1, 5, 11, 12, 13, 25, 88, 120):
    indices = fetch_research.contact_sheet_indices(frames, fetch_research.CONTACT_SHEET_SAMPLES)
    check(f"a {frames}-frame gif samples its first and last frame",
          indices[0] == 0 and indices[-1] == frames - 1, str(indices))
    check(f"...with no duplicate tile and a full grid at {frames} frames",
          len(indices) == len(set(indices))
          and (len(indices) < fetch_research.CONTACT_SHEET_COLUMNS
               or len(indices) % fetch_research.CONTACT_SHEET_COLUMNS == 0),
          str(indices))
check("an empty gif samples no frame", fetch_research.contact_sheet_indices(0, 12) == [])


def _raises_research(call) -> bool:
    try:
        call()
    except fetch_research.ResearchError:
        return True
    return False


class _BigResponse:
    class headers:
        @staticmethod
        def get_content_type() -> str:
            return "image/png"

    def read(self, _size: int) -> bytes:
        return b"0" * (fetch_research.MAX_RAW_BYTES + 1)

    def __enter__(self):
        return self

    def __exit__(self, *_exc) -> bool:
        return False


def _big_urlopen(*_args, **_kwargs):
    return _BigResponse()


_saved_urlopen = fetch_research.urllib.request.urlopen
fetch_research.urllib.request.urlopen = _big_urlopen
try:
    oversized = _raises_research(lambda: fetch_research.fetch_binary("https://x/huge.gif", 5))
finally:
    fetch_research.urllib.request.urlopen = _saved_urlopen
check("an image over the media budget is refused instead of written truncated", oversized)


class _ResponseHeaders:
    def get_content_charset(self) -> str:
        return "utf-8"


class _CapturedResponse:
    def __init__(self, body: bytes) -> None:
        self._body = body
        self.headers = _ResponseHeaders()

    def read(self, _size: int = -1) -> bytes:
        return self._body

    def __enter__(self):
        return self

    def __exit__(self, *_exc) -> bool:
        return False


seen_requests: list[object] = []


def _capture_urlopen(request, timeout: int = 0):
    seen_requests.append(request)
    return _CapturedResponse(b"ok")


fetch_research.urllib.request.urlopen = _capture_urlopen
try:
    fetch_research.fetch_url("https://r.jina.ai/https://x", 5, headers={"Authorization": "Bearer k"})
    captured = seen_requests[0] if seen_requests else None
finally:
    fetch_research.urllib.request.urlopen = _saved_urlopen
check("the bearer token is an unredirected header so a redirect cannot carry it",
      captured is not None
      and "Authorization" not in captured.headers
      and captured.unredirected_hdrs.get("Authorization") == "Bearer k",
      str(getattr(captured, "headers", None)))


def _html_binary(url: str, timeout: int) -> tuple[bytes, str]:
    return b"<!doctype html><html>", "text/html"


_saved_binary = fetch_research.fetch_binary
fetch_research.fetch_binary = _html_binary
try:
    code, out, err = run_cli(media_root, "https://x/blocked.png", "--fetch-media")
finally:
    fetch_research.fetch_binary = _saved_binary
check("an HTML answer under a .png URL is refused instead of saved",
      code == 2 and "did not answer image bytes" in err, err)

out_root = workspace("media-out")
(out_root / "bar.png").write_bytes(b"\x89PNG\r\n\x1a\n" + b"0" * 32)
code, out, err = run_cli(out_root, "bar.png", "--fetch-media", "--out", "custom")
check("--fetch-media honours --out instead of ignoring it",
      code == 0 and (out_root / "custom" / "media" / "bar.png").is_file(), err or out)


def _empty_then_proxy(url: str, timeout: int) -> str:
    if url.startswith(fetch_research.JINA_READER):
        return "Title: Proxy Page\n\n# Proxied\n\nbody\n"
    return "<html><body><script>x</script></body></html>"


_saved_fetch = fetch_research.fetch_url
fetch_research.fetch_url = _empty_then_proxy
try:
    _title, proxy_body, _kind, proxy_via = fetch_research.collect(
        "https://public.example.com/x",
        fetch_research.build_parser().parse_args(["https://public.example.com/x"]),
        WORK,
    )
finally:
    fetch_research.fetch_url = _saved_fetch
check("an empty HTML body falls back to the reader proxy inside collect",
      proxy_via == fetch_research.JINA_VIA and "Proxied" in proxy_body,
      f"{proxy_via} {proxy_body[:80]}")


def _empty_then_fail(url: str, timeout: int) -> str:
    if url.startswith(fetch_research.JINA_READER):
        raise fetch_research.ResearchError("proxy 429")
    return "<html><body></body></html>"


fetch_research.fetch_url = _empty_then_fail
try:
    proxy_error = ""
    try:
        fetch_research.collect(
            "https://public.example.com/x",
            fetch_research.build_parser().parse_args(["https://public.example.com/x"]),
            WORK,
        )
    except fetch_research.ResearchError as refusal:
        proxy_error = str(refusal)
finally:
    fetch_research.fetch_url = _saved_fetch
check("a failed proxy names the empty page as well as the proxy error",
      "no readable HTML" in proxy_error and "proxy 429" in proxy_error, proxy_error)

BING_RSS = """<?xml version="1.0" encoding="utf-8" ?><rss version="2.0"><channel>
<title>Bing: godot tween</title>
<item><title>Godot Tween &amp; Easing</title><link>https://docs.godotengine.org/en/stable/classes/class_tween.html</link><description>Use &lt;b&gt;TRANS_CUBIC&lt;/b&gt; with EASE_OUT.</description></item>
<item><title>Tween talk</title><link>https://example.com/tween-talk</link><description>Second result.</description></item>
<item><title>Bad scheme</title><link>javascript:alert(1)</link><description>skipped</description></item>
<item><title>Duplicate</title><link>https://docs.godotengine.org/en/stable/classes/class_tween.html</link><description>dup</description></item>
</channel></rss>"""

search_results = fetch_research.parse_search_rss(BING_RSS)
check("an RSS answer parses into title, url and snippet",
      [result.url for result in search_results] == [
          "https://docs.godotengine.org/en/stable/classes/class_tween.html",
          "https://example.com/tween-talk",
      ], str(search_results))
check("an RSS title decodes its entity and an entity-encoded snippet keeps its brackets",
      search_results[0].title == "Godot Tween & Easing"
      and search_results[0].snippet == "Use <b>TRANS_CUBIC</b> with EASE_OUT.", str(search_results[:1]))
check("a raw inline tag in a snippet is dropped before entities are decoded",
      fetch_research.preview_text("Use <b>TRANS_CUBIC</b> now") == "Use TRANS_CUBIC now",
      fetch_research.preview_text("Use <b>TRANS_CUBIC</b> now"))
check("a non-http link and a duplicate URL never become search results",
      len(search_results) == 2, str(search_results))
check("an HTML wall is not RSS and parses as no results",
      fetch_research.parse_search_rss("<html><body>complete the challenge</body></html>") == [])
long_preview = fetch_research.preview_text("word " * 100)
check("a long snippet is capped to one preview line",
      len(long_preview) <= fetch_research.PREVIEW_CHARS and long_preview.endswith("..."),
      long_preview)

_saved_fetch = fetch_research.fetch_url
_seen_search_urls: list[str] = []


def _rss_fetch(url: str, timeout: int) -> str:
    _seen_search_urls.append(url)
    return BING_RSS


fetch_research.fetch_url = _rss_fetch
try:
    search_root = workspace("search")
    search_code, search_out, search_err = run_cli(search_root, "--search", "godot tween")
    top_code, top_out, _top_err = run_cli(
        workspace("search-top"), "--search", "godot tween", "--top", "1"
    )
finally:
    fetch_research.fetch_url = _saved_fetch
check("--search lists ranked results without writing anything",
      search_code == 0 and search_err == "" and not (search_root / "reports").exists(),
      search_err or search_out)
check("...numbering the title, the URL and the snippet",
      "1. Godot Tween & Easing" in search_out
      and "https://docs.godotengine.org/en/stable/classes/class_tween.html" in search_out
      and "Use <b>TRANS_CUBIC</b> with EASE_OUT." in search_out, search_out)
check("...asking the search endpoint for its RSS shape",
      any("format=rss" in url and "q=godot+tween" in url for url in _seen_search_urls),
      str(_seen_search_urls))
check("...and ending on a next step",
      search_out.rstrip().splitlines()[-1].startswith("next:"), search_out)
check("--top caps how many search results are listed",
      top_code == 0 and "1. " in top_out and "2. " not in top_out, top_out)


def _wall_fetch(url: str, timeout: int) -> str:
    return "<html><body>please complete the challenge</body></html>"


fetch_research.fetch_url = _wall_fetch
try:
    wall_code, wall_out, wall_err = run_cli(workspace("search-wall"), "--search", "godot tween")
finally:
    fetch_research.fetch_url = _saved_fetch
check("a search endpoint that answers a wall is a refused call, not an empty list",
      wall_code == 2 and wall_out == "" and "no search results" in wall_err, wall_err)

_parallel_barrier = threading.Barrier(2, timeout=5)


def _barrier_fetch(url: str, timeout: int) -> str:
    _parallel_barrier.wait()
    return PAGE


fetch_research.fetch_url = _barrier_fetch
outcomes: list[fetch_research.SourceOutcome] = []
barrier_detail = ""
try:
    parallel_args = fetch_research.build_parser().parse_args(
        ["--workers", "2", "https://a.example/page", "https://b.example/page"]
    )
    try:
        outcomes = fetch_research.collect_many(
            ["https://a.example/page", "https://b.example/page"], parallel_args, WORK
        )
        barrier_detail = str(outcomes)
    except threading.BrokenBarrierError as refusal:
        barrier_detail = f"fetches ran one after another: {refusal}"
finally:
    fetch_research.fetch_url = _saved_fetch
check("--workers 2 fetches two sources at the same time (only two threads pass the barrier)",
      [outcome.source for outcome in outcomes] == ["https://a.example/page", "https://b.example/page"]
      and all(not outcome.error for outcome in outcomes), barrier_detail)


def _batch_fetch(url: str, timeout: int) -> str:
    if "missing" in url:
        raise fetch_research.FetchError(f"could not fetch `{url}`: 404", 404)
    return PAGE


fetch_research.fetch_url = _batch_fetch
try:
    batch_root = workspace("batch")
    batch_code, batch_out, batch_err = run_cli(
        batch_root, "https://one.example/page", "https://missing.example/page",
        "https://two.example/page", "--digest-only",
    )
    written_root = workspace("batch-write")
    write_code, write_out, write_err = run_cli(
        written_root, "https://one.example/page", "https://two.example/page"
    )
finally:
    fetch_research.fetch_url = _saved_fetch
check("a batch with one refused URL answers the rest and exits 0",
      batch_code == 0 and batch_err == "", batch_err or batch_out)
check("...numbering every source in the order it was passed",
      all(f"[{position}/3]" in batch_out for position in (1, 2, 3)), batch_out)
check("...reporting the refused URL as an error line instead of aborting the batch",
      "error      could not fetch `https://missing.example/page`: 404" in batch_out, batch_out)
check("...summarizing the ok and failed counts", "sources    2 ok, 1 failed" in batch_out, batch_out)
check("...writing nothing with --digest-only", not (batch_root / "reports").exists(), batch_out)
check("a batch writes one capture per source when --digest-only is absent",
      write_code == 0
      and len(list((written_root / "reports" / "research").glob("*.md"))) == 2,
      write_err or write_out)
check("...letting two identical titles land as two files instead of one overwrite",
      (written_root / "reports" / "research" / "godot-tween-notes.md").is_file()
      and (written_root / "reports" / "research" / "godot-tween-notes-2.md").is_file(),
      write_out)

force_root = workspace("batch-force")
fetch_research.fetch_url = _batch_fetch
try:
    force_code, force_out, force_err = run_cli(
        force_root, "https://one.example/page", "https://two.example/page", "--force"
    )
    malformed_code, malformed_out, malformed_err = run_cli(
        workspace("batch-malformed"), "https://one.example/page", "https://[oops", "--digest-only"
    )
finally:
    fetch_research.fetch_url = _saved_fetch
check("--force in a batch still keeps two same-titled sources apart",
      force_code == 0
      and {path.name for path in (force_root / "reports" / "research").glob("*.md")}
      == {"godot-tween-notes.md", "godot-tween-notes-2.md"}, force_err or force_out)
check("a malformed URL is one error line in the batch, not an aborted run",
      malformed_code == 0 and malformed_err == ""
      and "error      `https://[oops` is not a valid URL" in malformed_out
      and "sources    1 ok, 1 failed" in malformed_out, malformed_err or malformed_out)

fetch_research.fetch_url = _batch_fetch
try:
    rerun_code, rerun_out, rerun_err = run_cli(
        force_root, "https://one.example/page", "https://two.example/page", "--force"
    )
finally:
    fetch_research.fetch_url = _saved_fetch
check("--force re-run overwrites the same two captures instead of numbering a new one",
      rerun_code == 0
      and {path.name for path in (force_root / "reports" / "research").glob("*.md")}
      == {"godot-tween-notes.md", "godot-tween-notes-2.md"}, rerun_err or rerun_out)


def _one_refused_fetch(url: str, timeout: int) -> str:
    if "one" in url:
        raise fetch_research.FetchError(f"could not fetch `{url}`: 404", 404)
    return PAGE


fetch_research.fetch_url = _one_refused_fetch
try:
    partial_code, partial_out, partial_err = run_cli(
        force_root, "https://one.example/page", "https://two.example/page", "--force"
    )
finally:
    fetch_research.fetch_url = _saved_fetch
research_dir = force_root / "reports" / "research"
check("a --force re-run never writes one source over another same-titled source's capture",
      partial_code == 0
      and "source: https://one.example/page" in (research_dir / "godot-tween-notes.md").read_text(encoding="utf-8")
      and "source: https://two.example/page" in (research_dir / "godot-tween-notes-2.md").read_text(encoding="utf-8"),
      partial_err or partial_out)


def _all_refused_fetch(url: str, timeout: int) -> str:
    raise fetch_research.FetchError(f"could not fetch `{url}`: 404", 404)


fetch_research.fetch_url = _all_refused_fetch
try:
    refused_code, refused_out, refused_err = run_cli(
        workspace("batch-refused"), "https://a.example/x", "https://b.example/y", "--digest-only"
    )
finally:
    fetch_research.fetch_url = _saved_fetch
check("a batch where every source refused exits 2 and still prints the summary",
      refused_code == 2 and refused_err == "" and "sources    0 ok, 2 failed" in refused_out,
      refused_err or refused_out)

grep_root = workspace("grep")
(grep_root / "page.html").write_text(PAGE, encoding="utf-8")
grep_code, grep_out, grep_err = run_cli(grep_root, "page.html", "--digest-only", "--grep", "TRANS_CUBIC")
check("--grep prints the matching body line with its line number",
      grep_code == 0 and re.search(r"L\d+: .*TRANS_CUBIC", grep_out) is not None,
      grep_err or grep_out)
check("...and how many lines matched", "matches    1 of 1" in grep_out, grep_out)
query_code, query_out, _query_err = run_cli(
    grep_root, "page.html", "--digest-only", "--query", "cubic missing"
)
check("--query matches any plain term, case-insensitively",
      query_code == 0 and re.search(r"L\d+: .*TRANS_CUBIC", query_out) is not None, query_out)
invalid_code, _invalid_out, invalid_err = run_cli(
    grep_root, "page.html", "--digest-only", "--grep", "("
)
check("an invalid --grep regex is refused", invalid_code == 2 and "regex" in invalid_err, invalid_err)

cap_root = workspace("grep-cap")
(cap_root / "long.md").write_text(
    ("filler line\n" * 40) + "the TRANS_CUBIC line\n", encoding="utf-8"
)
cap_code, cap_out, cap_err = run_cli(
    cap_root, "long.md", "--digest-only", "--max-chars", "100", "--grep", "TRANS_CUBIC"
)
check("--grep still finds a line past the --max-chars cut",
      cap_code == 0 and "matches    1 of 1" in cap_out and "TRANS_CUBIC" in cap_out,
      cap_err or cap_out)

line_root = workspace("grep-line")
(line_root / "page.html").write_text(PAGE, encoding="utf-8")
line_code, line_out, line_err = run_cli(line_root, "page.html", "--grep", "TRANS_CUBIC")
saved_path = re.search(r"capture\s+(\S+)", line_out)
hit_line = re.search(r"L(\d+): .*TRANS_CUBIC", line_out)
saved_lines = (
    (line_root / saved_path.group(1)).read_text(encoding="utf-8").splitlines()
    if saved_path else []
)
reported_line = int(hit_line.group(1)) if hit_line else 0
check("the --grep line number names the line in the capture file it printed",
      line_code == 0 and 0 < reported_line <= len(saved_lines)
      and "TRANS_CUBIC" in saved_lines[reported_line - 1], line_err or line_out)

code_root = workspace("grep-code")
(code_root / "notes.md").write_text(
    "# Notes\n\nvar items: Array<int> = []\n\n" + ("x" * 400) + " NEEDLE end\n",
    encoding="utf-8",
)
code_code, code_out, code_err = run_cli(
    code_root, "notes.md", "--digest-only", "--grep", "Array"
)
check("a body match preview keeps the captured code untouched (no HTML cleaning)",
      code_code == 0 and "Array<int>" in code_out, code_err or code_out)
window_code, window_out, window_err = run_cli(
    code_root, "notes.md", "--digest-only", "--grep", "NEEDLE"
)
check("a match further along a long line is windowed into view",
      window_code == 0 and re.search(r"L\d+: .*NEEDLE", window_out) is not None,
      window_err or window_out)

cut_root = workspace("grep-capture-cut")
(cut_root / "long.md").write_text(
    ("filler line\n" * 40) + "the TRANS_CUBIC line\n", encoding="utf-8"
)
cut_code, cut_out, cut_err = run_cli(
    cut_root, "long.md", "--max-chars", "100", "--grep", "TRANS_CUBIC"
)
check("a capture cut by --max-chars reports the matches past the cut instead of a missing line",
      cut_code == 0 and "matches    0 of 0" in cut_out
      and "1 more match(es) lie past --max-chars" in cut_out, cut_err or cut_out)
blank_grep_code, _blank_grep_out, blank_grep_err = run_cli(
    grep_root, "page.html", "--digest-only", "--grep", "   "
)
check("a blank --grep is refused instead of reading as no filter",
      blank_grep_code == 2 and "non-empty pattern" in blank_grep_err, blank_grep_err)
blank_query_code, _blank_query_out, blank_query_err = run_cli(
    grep_root, "page.html", "--digest-only", "--query", " "
)
check("a blank --query is refused instead of reading as no filter",
      blank_query_code == 2 and "non-empty term" in blank_query_err, blank_query_err)


def _research_fetch(url: str, timeout: int) -> str:
    if url.startswith(fetch_research.SEARCH_URL):
        return BING_RSS
    parts = urlsplit(url)
    if parts.scheme == "https" and parts.hostname == "docs.godotengine.org":
        return PAGE
    raise fetch_research.FetchError(f"could not fetch `{url}`: 404", 404)


lookalike_refused = False
try:
    _research_fetch("https://docs.godotengine.org.evil.example/x.html", 10)
except fetch_research.FetchError:
    lookalike_refused = True
check(
    "the docs host is matched by hostname, so a lookalike prefix host is refused",
    _research_fetch("https://docs.godotengine.org/en/stable/x.html", 10) == PAGE and lookalike_refused,
)


fetch_research.fetch_url = _research_fetch
try:
    research_root = workspace("research")
    research_code, research_out, research_err = run_cli(
        research_root, "--research", "godot tween", "--digest-only"
    )
finally:
    fetch_research.fetch_url = _saved_fetch
check("--research searches, fetches the top results and digests them",
      research_code == 0 and research_err == "" and 'research "godot tween"' in research_out,
      research_err or research_out)
check("...showing the fetched page's headings beside its result position",
      "[1/2] Godot Tween Notes" in research_out and "1. Easing curves" in research_out,
      research_out)
check("...reporting the result that refused as an error line",
      "[2/2] https://example.com/tween-talk" in research_out and "404" in research_out,
      research_out)
check("...summarizing the batch", "sources    1 ok, 1 failed" in research_out, research_out)
check("...and writing nothing with --digest-only",
      not (research_root / "reports").exists(), research_out)

refuse_root = workspace("refuse")
slug_code, _slug_out, slug_err = run_cli(
    refuse_root, "https://a.example/x", "https://b.example/x", "--slug", "one"
)
check("--slug with two sources is refused instead of naming both the same",
      slug_code == 2 and "applies to one source" in slug_err, slug_err)
show_code, _show_out, show_err = run_cli(
    refuse_root, "https://a.example/x", "https://b.example/x", "--show"
)
check("--show with two sources is refused instead of printing two bodies",
      show_code == 2 and "applies to one source" in show_err, show_err)
search_source_code, _search_source_out, search_source_err = run_cli(
    refuse_root, "--search", "godot", "https://a.example/x"
)
check("--search with a source argument is refused",
      search_source_code == 2 and "source arguments" in search_source_err, search_source_err)
empty_code, _empty_out, empty_err = run_cli(refuse_root)
check("no source and no query is a refused call",
      empty_code == 2 and "pass a source URL" in empty_err, empty_err)

_prefetch_calls: list[str] = []


def _counted_fetch(url: str, timeout: int) -> str:
    _prefetch_calls.append(url)
    return BING_RSS


fetch_research.fetch_url = _counted_fetch
try:
    blank_code, blank_out, blank_err = run_cli(refuse_root, "--search", "   ")
    blank_calls = list(_prefetch_calls)
    _prefetch_calls.clear()
    regex_code, regex_out, regex_err = run_cli(
        refuse_root, "--research", "godot", "--grep", "(", "--digest-only"
    )
    regex_calls = list(_prefetch_calls)
finally:
    fetch_research.fetch_url = _saved_fetch
check("a blank --search query is refused before any network call",
      blank_code == 2 and blank_out == "" and "non-empty query" in blank_err and not blank_calls,
      blank_err or str(blank_calls))
check("--research with an invalid --grep is refused before the search request is spent",
      regex_code == 2 and regex_out == "" and "regex" in regex_err and not regex_calls,
      regex_err or str(regex_calls))

JINA_SEARCH_JSON = """{"code":200,"data":[
 {"title":"Godot Tween &amp; Easing","url":"https://docs.godotengine.org/en/stable/classes/class_tween.html","description":"Use &lt;b&gt;TRANS_CUBIC&lt;/b&gt; with EASE_OUT."},
 {"title":"Tween talk","url":"https://example.com/tween-talk","description":"Second result."},
 {"title":"Bad scheme","url":"javascript:alert(1)","description":"skipped"},
 {"title":"Duplicate","url":"https://docs.godotengine.org/en/stable/classes/class_tween.html","description":"dup"}
]}"""
jina_results = fetch_research.parse_jina_search(JINA_SEARCH_JSON)
check("a Jina JSON answer parses into title, url and snippet",
      [result.url for result in jina_results] == [
          "https://docs.godotengine.org/en/stable/classes/class_tween.html",
          "https://example.com/tween-talk",
      ], str(jina_results))
check("...decoding entities and keeping an entity-encoded snippet's brackets",
      jina_results[0].title == "Godot Tween & Easing"
      and jina_results[0].snippet == "Use <b>TRANS_CUBIC</b> with EASE_OUT.", str(jina_results[:1]))
check("a non-http entry and a duplicate URL never become Jina results",
      len(jina_results) == 2, str(jina_results))
check("a Jina answer with no data list is no results, not a crash",
      fetch_research.parse_jina_search('{"code":200}') == [])
check("a Jina answer that is not JSON is a refused call",
      _raises_research(lambda: fetch_research.parse_jina_search("<html>wall</html>")))

key_root = workspace("jina-key")
(key_root / ".env").write_text(
    "# local secrets\nOTHER=1\nJINA_API_KEY='fake_key_quoted'\n", encoding="utf-8"
)
check("jina_api_key reads the key out of <root>/.env, quotes stripped",
      fetch_research.jina_api_key(key_root) == "fake_key_quoted",
      fetch_research.jina_api_key(key_root))
check("a missing .env leaves the key unset instead of raising",
      fetch_research.jina_api_key(workspace("jina-none")) == "")
os.environ[fetch_research.JINA_ENV] = "fake_env_key"
try:
    check("the environment's JINA_API_KEY wins over the .env file",
          fetch_research.jina_api_key(key_root) == "fake_env_key",
          fetch_research.jina_api_key(key_root))
finally:
    os.environ.pop(fetch_research.JINA_ENV, None)

comment_root = workspace("jina-comment")
(comment_root / ".env").write_text(
    'JINA_API_KEY=abc123 # search key\nQUOTED="abc # not a comment"\nEMPTY= # optional\n',
    encoding="utf-8",
)
check("an unquoted .env value is cut at its inline comment",
      fetch_research.jina_api_key(comment_root) == "abc123",
      fetch_research.jina_api_key(comment_root))
check("a quoted .env value keeps its # inside the quotes",
      fetch_research.dotenv_value(comment_root / ".env", "QUOTED") == "abc # not a comment",
      fetch_research.dotenv_value(comment_root / ".env", "QUOTED"))
check("an empty .env value followed by a comment reads as unset",
      fetch_research.dotenv_value(comment_root / ".env", "EMPTY") == "",
      fetch_research.dotenv_value(comment_root / ".env", "EMPTY"))
bom_root = workspace("jina-bom")
(bom_root / ".env").write_bytes(b"\xef\xbb\xbfJINA_API_KEY=bom_key\n")
check("a .env saved with a UTF-8 BOM still yields its key",
      fetch_research.jina_api_key(bom_root) == "bom_key", fetch_research.jina_api_key(bom_root))
check("a search snippet keeps literal angle-bracket text",
      fetch_research.preview_text("Use Array&lt;int&gt; here") == "Use Array<int> here",
      fetch_research.preview_text("Use Array&lt;int&gt; here"))

_saved_fetch = fetch_research.fetch_url
_jina_calls: list[tuple[str, dict[str, str]]] = []


def _keyed_search_fetch(url: str, timeout: int, headers: dict[str, str] | None = None) -> str:
    _jina_calls.append((url, dict(headers or {})))
    if url.startswith(fetch_research.JINA_SEARCH):
        return JINA_SEARCH_JSON
    if url.startswith(fetch_research.SEARCH_URL):
        return BING_RSS
    raise fetch_research.FetchError(f"could not fetch `{url}`: 404", 404)


keyed_root = workspace("jina-search")
(keyed_root / ".env").write_text("JINA_API_KEY=fake_key_123\n", encoding="utf-8")
_jina_calls.clear()
fetch_research.fetch_url = _keyed_search_fetch
try:
    keyed_code, keyed_out, keyed_err = run_cli(keyed_root, "--search", "godot tween")
    keyed_trace = list(_jina_calls)
finally:
    fetch_research.fetch_url = _saved_fetch
jina_call = next(
    (call for call in keyed_trace if call[0].startswith(fetch_research.JINA_SEARCH)), None
)
jina_headers = jina_call[1] if jina_call else {}
check("with JINA_API_KEY set, --search asks s.jina.ai with the bearer token",
      keyed_code == 0 and keyed_err == "" and jina_call is not None
      and "q=godot+tween" in jina_call[0]
      and jina_headers.get("Authorization") == "Bearer fake_key_123", str(keyed_trace))
check("...requesting JSON search results without page bodies (no-content)",
      jina_headers.get("Accept") == "application/json"
      and jina_headers.get("X-Respond-With") == "no-content", str(jina_headers))
check("...printing which engine answered", "via        jina-search" in keyed_out, keyed_out)
check("...and listing the Jina result", "1. Godot Tween & Easing" in keyed_out, keyed_out)


def _jina_refuses_fetch(url: str, timeout: int, headers: dict[str, str] | None = None) -> str:
    _jina_calls.append((url, dict(headers or {})))
    if url.startswith(fetch_research.JINA_SEARCH):
        raise fetch_research.FetchError(f"could not fetch `{url}`: 402", 402)
    if url.startswith(fetch_research.SEARCH_URL):
        return BING_RSS
    raise fetch_research.FetchError(f"could not fetch `{url}`: 404", 404)


_jina_calls.clear()
fetch_research.fetch_url = _jina_refuses_fetch
try:
    fallback_code, fallback_out, fallback_err = run_cli(keyed_root, "--search", "godot tween")
    fallback_trace = list(_jina_calls)
finally:
    fetch_research.fetch_url = _saved_fetch
check("a Jina refusal (402/429) falls back to Bing RSS instead of failing the search",
      fallback_code == 0 and fallback_err == "" and "1. Godot Tween & Easing" in fallback_out,
      fallback_err or fallback_out)
check("...naming the engine that actually answered", "via        bing-rss" in fallback_out,
      fallback_out)
check("...and the Bing request carries no Authorization header",
      all(not headers for url, headers in fallback_trace
          if not url.startswith(fetch_research.JINA_SEARCH)), str(fallback_trace))
check("...saying in the header that Jina was refused and what it answered",
      "note       Jina Search failed" in fallback_out and "402" in fallback_out,
      fallback_out)


def _both_refused_fetch(url: str, timeout: int, headers: dict[str, str] | None = None) -> str:
    raise fetch_research.FetchError(f"could not fetch `{url}`: 402", 402)


fetch_research.fetch_url = _both_refused_fetch
try:
    both_code, _both_out, both_err = run_cli(keyed_root, "--search", "godot tween")
finally:
    fetch_research.fetch_url = _saved_fetch
check("when Bing also refuses, the error keeps the Jina refusal reason",
      both_code == 2 and "Jina Search failed" in both_err, both_err)


def _jina_garbage_fetch(url: str, timeout: int, headers: dict[str, str] | None = None) -> str:
    _jina_calls.append((url, dict(headers or {})))
    if url.startswith(fetch_research.JINA_SEARCH):
        return '{"code":200}'
    if url.startswith(fetch_research.SEARCH_URL):
        return BING_RSS
    raise fetch_research.FetchError(f"could not fetch `{url}`: 404", 404)


_jina_calls.clear()
fetch_research.fetch_url = _jina_garbage_fetch
try:
    garbage_code, garbage_out, _garbage_err = run_cli(keyed_root, "--search", "godot tween")
finally:
    fetch_research.fetch_url = _saved_fetch
check("a Jina answer with no results also falls back to Bing RSS",
      garbage_code == 0 and "via        bing-rss" in garbage_out, garbage_out)


def _reader_auth_fetch(url: str, timeout: int, headers: dict[str, str] | None = None) -> str:
    _jina_calls.append((url, dict(headers or {})))
    if url.startswith(fetch_research.JINA_READER):
        return "Title: Health bar\n\n# Bars\n"
    raise fetch_research.FetchError(f"could not fetch `{url}`: 403", 403)


_jina_calls.clear()
fetch_research.fetch_url = _reader_auth_fetch
try:
    _raw, auth_via = fetch_research.fetch_page(
        "https://wiki.leagueoflegends.com/en-us/Health_bar", 5, api_key="fake_key_123"
    )
    auth_trace = list(_jina_calls)
    _raw, keyless_via = fetch_research.fetch_page(
        "https://wiki.leagueoflegends.com/en-us/Health_bar", 5
    )
    keyless_trace = list(_jina_calls)
finally:
    fetch_research.fetch_url = _saved_fetch
auth_direct = next(call for call in auth_trace if call[0].startswith("https://wiki."))
auth_reader = next(call for call in auth_trace if call[0].startswith(fetch_research.JINA_READER))
check("the keyed reader fallback sends the bearer token only to r.jina.ai",
      auth_via == fetch_research.JINA_VIA
      and auth_reader[1].get("Authorization") == "Bearer fake_key_123"
      and "Authorization" not in auth_direct[1], str(auth_trace))
check("a keyless reader fallback sends no Authorization header at all",
      keyless_via == fetch_research.JINA_VIA
      and all(not headers for _url, headers in keyless_trace[2:]), str(keyless_trace))


def _stale_key_reader_fetch(url: str, timeout: int, headers: dict[str, str] | None = None) -> str:
    seen_headers = dict(headers or {})
    _jina_calls.append((url, seen_headers))
    if url.startswith(fetch_research.JINA_READER):
        if seen_headers.get("Authorization"):
            raise fetch_research.FetchError(f"could not fetch `{url}`: 401", 401)
        return "Title: Keyless Reader\n\n# Body\n"
    raise fetch_research.FetchError(f"could not fetch `{url}`: 403", 403)


_jina_calls.clear()
fetch_research.fetch_url = _stale_key_reader_fetch
try:
    stale_raw, stale_via = fetch_research.fetch_page(
        "https://wiki.leagueoflegends.com/en-us/Health_bar", 5, api_key="stale_key"
    )
    stale_trace = list(_jina_calls)
finally:
    fetch_research.fetch_url = _saved_fetch
check("a refused Jina key still gets the reader's answer keyless",
      stale_via == fetch_research.JINA_VIA and "Keyless Reader" in stale_raw
      and len(stale_trace) == 3 and "Authorization" not in stale_trace[-1][1],
      str(stale_trace))

if _saved_jina_env is not None:
    os.environ[fetch_research.JINA_ENV] = _saved_jina_env

failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
shutil.rmtree(WORK, ignore_errors=True)
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)

