---
paths:
  - "Server/**"
---

# Server

- The migrations must apply to a fresh database in order; the parity gate applies them to
  a real PostgreSQL when `psql` is present and answers for what the views and RPCs do.
- `create or replace view` cannot add a column in the middle of a view, so a view change
  that only looks harmless can stop the whole chain — that gate is where it shows.
- The Deno entrypoints are typechecked against a pinned lockfile: regenerate the lockfile
  with `deno cache` rather than editing it.
