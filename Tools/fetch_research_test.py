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
    not silently clobbered, and the digest's last line is the `next:` the caller acts on.

`--transcript-file` is what makes the offline cases possible, and it is also the documented
recovery for a video this tool cannot caption: the same path serves the test and the real failure.
"""

from __future__ import annotations

import contextlib
import importlib.util
import io
import shutil
import tempfile
from pathlib import Path

MODULE = Path(__file__).with_name("fetch_research.py")
WORK = Path(tempfile.mkdtemp(prefix="fetch-research-test-"))

spec = importlib.util.spec_from_file_location("fetch_research", MODULE)
fetch_research = importlib.util.module_from_spec(spec)
spec.loader.exec_module(fetch_research)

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

check("a slug folds punctuation and case", fetch_research.slugify("Hello, World!") == "hello-world",
      fetch_research.slugify("Hello, World!"))
long_slug = fetch_research.slugify("word " * 40)
check("a long title is capped at the slug budget", len(long_slug) <= fetch_research.SLUG_MAX, long_slug)
check("an empty title falls back instead of returning nothing",
      fetch_research.slugify("!!!", fallback="capture") == "capture")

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
check("...and the digest quoting the capture path",
      "reports/research/godot-tween-notes.md" in out, out)
check("...ending on the next step, as every tool here does", out.rstrip().splitlines()[-1].startswith("next:"), out)
check("...and naming the heading so the reader can jump", "1. Easing curves" in out, out)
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

failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
shutil.rmtree(WORK, ignore_errors=True)
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)

