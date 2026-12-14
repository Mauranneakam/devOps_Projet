# Postmortem — HighErrorRate on the dev environment

**Status:** resolved · **Severity:** critical · **Duration:** ~11 minutes (03:55 – 04:06)
**Author:** Mauranne · **Reviewers:** Audrey, Roland

## Summary

Sustained synthetic traffic on the `/boom` test route drove the HTTP 5xx error ratio
above 10 % (peaking at 27 %) for about 9 minutes. The `HighErrorRate` alert fired.
The responder identified the traffic source, stopped the loop, and the error ratio
returned to zero within one minute. No data was lost and no rollback was required.

## Impact

- Duration of degradation: ~11 minutes (03:55 – 04:06)
- Users impacted: all clients of the dev API; ~30 % of requests to /boom returned 500
- Data: none lost (database untouched)

## Timeline

See [incident-timeline.md](incident-timeline.md) for the timestamped events.

## Root cause — 5 Whys

1. **Why did users get 5xx errors?** The /boom route returns HTTP 500 in ~30 % of calls by design.
2. **Why was that route called in a loop?** The load-generation loop used to exercise the alerts kept running unattended after the alert test.
3. **Why did nothing stop it?** There is no guardrail around synthetic fault-injection traffic; it targets the same service as real traffic.
4. **Why is there no separation?** The project has a single environment (dev) where test routes and normal traffic coexist.
5. **Why a single environment?** Isolating fault injection (a second namespace or route toggle) was not planned when the test endpoints were added.

**Root cause:** fault-injection traffic runs against the same environment as
normal traffic, with no isolation and no automatic stop.

## What went well / What went wrong

| Went well | Went wrong |
| --- | --- |
| Alert detected the degradation in under 2 min | Detection required a human watching the dashboard |
| Runbook gave a fast, repeatable procedure | The faulty traffic source was not stopped automatically |
| Logs (Loki) confirmed the /boom errors | No separation between synthetic and real traffic |

## Action items

| # | Action | Type | Owner | Deadline |
| --- | --- | --- | --- | --- |
| 1 | Add a Spring profile so the /boom and /slow test routes are disabled by default (enabled only with a test profile) | prevent | Mauranne | 2026-12-15 |
| 2 | Add a "stop the traffic loop first" step at the top of the HighErrorRate runbook scenario | prepare | Mauranne | 2026-12-15 |
| 3 | Review the CI pipeline for an automatic rollback or canary step when HighErrorRate fires; document the decision in the README if not implemented | prevent | Audrey | 2026-12-15 |
| 4 | Verify the runbook links in the alert annotations resolve on the merged main branch before submission | detect | Whole team (anyone who merges) | 2026-12-15  |