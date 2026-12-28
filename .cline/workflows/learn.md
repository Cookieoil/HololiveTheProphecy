---
description: Turn a URL or a talk into a bounded, cited note the Plan model can use - capture first, then map it onto this repository's rules.
---

# Learn

The repository can answer "what is here" better than almost any checkout (`Docs/symbols.tsv`,
`repo_context`), and `context7` answers for a library whose docs it already holds.
What neither covers is the third source an engine upgrade actually needs: a GDC talk, a Godot
proposal thread, a Spine-Mono changelog, a blog post about the technique someone just shipped.
Pasting one into the conversation costs tens of KB of HTML boilerplate and a YouTube link yields a
consent page - so the Plan model either spends its window or invents the content. This command is
the elbow: capture once, cite by line, keep the finding and not the page.

## Steps

1. **Judge before capturing.** `python Tools/fetch_research.py "<url>" --digest-only` prints the
   title, the heading list and the size without writing anything. A capture that is mostly chrome
   is obvious here for one screen of output instead of one read.
2. **Capture it.** Drop `--digest-only`, add `--slug <short-name>` when the title makes a bad file
   name. The capture lands under `reports/research/` (gitignored) and the digest prints its path
   and `next:` line. A YouTube link is the same command: the tool tries the watch page's caption
   track, then `yt-dlp` if it is installed, and otherwise refuses with the two recoveries - ask the
   user for the exported `.vtt`/`.srt`/`.json3` and pass it with `--transcript-file`. A page's images
   stay in the capture as `![alt](url)`; when a picture or animation *is* the point,
   `python Tools/fetch_research.py "<image-url>" --fetch-media` saves it under `reports/research/media`
   and, for a gif, tiles the whole animation into a contact sheet - view either with `read_files`.
3. **Read it by range.** `repo_log_tail` is for `reports/` logs; a capture is read with a line range
   over the digest's heading list, so a 40-minute talk costs the two sections that matter. A
   transcript line carries `[MM:SS]`, which is the citation the note below quotes.
4. **Extract three to seven claims, each anchored.** The anchor is `reports/research/<slug>.md:120`
   or the timestamp. A claim with no anchor is the summary nobody can check, and this repository's
   whole `PLAN.md` contract is built on the opposite rule.
5. **Map it onto what the repo already decided.** For each claim, name the rule it touches: the
   engine version and idiom rules in `AGENTS.md`, the ADRs under `.agents/adr/`, the data pipeline
   (`Data/json/` is the source of truth), and the gates it would have to pass. A technique that
   contradicts an ADR is not wrong - it is a `grill-with-docs` conversation, and saying so is the
   most valuable line this command produces.
6. **Ask where it lands.** One `ask_question`: fold it into `PLAN.md` as an anchored finding (the
   usual answer for a technique an upcoming change uses), write it as an ADR (a decision that will
   be re-litigated), or drop it. Never write code from a capture - an external technique enters the
   tree the way any other change does, behind a flag and through `/plan`.
7. **Say what the capture cost and where it is.** The final line names the path, the claim count and
   the decision, so the next session can re-read the evidence without re-fetching it.

## Many sources at once

- **Find before fetching.** `python Tools/fetch_research.py --search "<query>"` prints ranked
  title/URL/snippet lines (Jina Search when `JINA_API_KEY` is set, else Bing's RSS answer) and
  writes nothing; `--top N` caps the list.
- **The Jina key is optional.** `JINA_API_KEY` in the environment or the gitignored `.env` switches
  `--search`/`--research` to `s.jina.ai` (the report shows `via jina-search`) and authenticates the
  `r.jina.ai` reader fallback; keyless, or when Jina refuses, the search falls back to Bing RSS.
  The key is sent only to those two hosts and is never printed or captured.
- **One call, many pages.** Pass several URLs (`fetch_research.py <url> <url> --digest-only`) or
  `--research "<query>" --top 5 --digest-only` to search and fetch the top hits in parallel. The
  report prints one bounded block per source (headings, plus `--grep <regex>` / `--query <terms>`
  lines with line numbers) and an `ok`/`failed` count; one refused URL is an error line, not an
  aborted batch.
- **Read-only is `--digest-only`.** `--search` never writes, and a batch or `--research` with
  `--digest-only` leaves `reports/` untouched, so a plan-mode turn can research without mutating
  the tree.

## Guardrails

- **The capture is evidence, not source of truth.** A fact worth keeping is lifted into `PLAN.md`,
  an ADR or a `GDTest/` case; `reports/` is gitignored and a clone does not have it.
- **Never cite a page you did not capture.** A URL in a finding resolves to whatever the page says
  today; the capture plus its `sha256` line is what makes the claim checkable next month.
- **A number from a talk is a locked value candidate, not a locked value.** It goes into the plan's
  Locked Values only with its source named, exactly as `/plan` requires.
- **`yt-dlp` is optional, never required.** If it is missing, that is a one-line refusal and an
  exported transcript, not an install step a fresh clone cannot run.
- **A bot wall is not a dead end.** A `403`/`429`/`503` on a public URL is retried once through the
  reader proxy (recorded in the capture as `via: jina-reader`); `--no-fallback` refuses it, a private
  host is never proxied, and a `404` is a wrong URL to fix rather than a wall to route around.
