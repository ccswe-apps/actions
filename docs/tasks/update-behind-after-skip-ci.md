# Update-behind after `[skip ci]` merges

`dependabot.yml`'s `update-behind` job updates auto-merge bot PRs (`app/dependabot`, `app/andy-the-messenger-robot`) that are `BEHIND` base, but it runs only on a push to the default branch. A `[skip ci]` squash merge (docs-only PRs, per `~/src/CLAUDE.md` § Midworld repos) starts no workflow, so bot PRs it leaves behind stall with green checks and auto-merge on. Seen 2026-12-14: smokinglog-android #176 (`[skip ci]`) merged ahead of the dispatched update #175, which sat `BEHIND` until updated by hand.

`recover-update-prs` (the same job's conflicting-PR recovery) has the same gap.

## Steps

1. Give the callers a trigger that `[skip ci]` doesn't suppress, and run `update-behind` on it:
   - add `schedule` (hourly is enough) to the callers' `on:` in each repo that calls `dependabot.yml` through a build workflow (Android, .NET, npm, nanoFramework callers; find them with `audit.py` or `gh search code`), and extend `update-behind`'s `if:` to `github.event_name == 'schedule'`;
   - make sure `schedule` runs only `update-behind` and its recovery step, not the build or release jobs (their `if:` conditions must exclude it), so a scheduled run costs seconds.
   - Alternative to weigh first: a `pull_request: types: [closed]` trigger doesn't help (`[skip ci]` suppresses it too).
2. If callers change, update `ccswe-apps/repo-standards` templates and `audit.py` so new repos get the trigger.
3. Release (`gh workflow run release.yml -f bump=minor`), then verify in one consumer: merge a `[skip ci]` docs PR while a bot PR with auto-merge is open, and confirm the next scheduled run updates it.
4. Note the behavior in the README's Dependabot section.
