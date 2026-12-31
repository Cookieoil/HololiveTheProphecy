# Security Policy

## Reporting a vulnerability

Please **do not** open a public issue for a security problem. Report it privately through
GitHub's private vulnerability reporting on this repository:
<https://github.com/TheGreatJellyfish/HololiveTheProphecy/security/advisories/new>.

Include the affected version (`config/version` in
[project.godot](https://github.com/TheGreatJellyfish/HololiveTheProphecy/blob/main/project.godot),
also printed by the game), the surface below that is affected, and how to reproduce it. A partial
report is welcome; please send it early rather than waiting for a complete one.

## Scope

In scope:

- the shipped game client builds (the Windows, Linux and Web archives attached to a release);
- the telemetry-ingest Edge Function (`Server/supabase/functions/telemetry-ingest`);
- the Cloudflare edge gateway that fronts it (`Server/gateway/`);
- the Supabase migrations and analytics views (`Server/supabase/migrations/`);
- the CI/CD pipeline and its credentials handling (`.github/workflows/`, `.github/actions/`).

Out of scope:

- the Supabase **publishable** key in `project.godot` (`[telemetry] anon_key`) and the telemetry
  endpoint URL: both ship inside the client and are public by design (`.gitleaks.toml` allowlists
  the key for exactly that reason);
- the Godot engine itself: report to <https://github.com/godotengine/godot>;
- balance data and gameplay bugs in `Data/json/`: those are ordinary issues, not security reports.

## Supported versions

Security fixes land on `main` and in the next release tag; older release tags are not maintained.
