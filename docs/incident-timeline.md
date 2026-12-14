# Incident timeline — HighErrorRate on dev

Roles: Mauranne played both roles (saboteur and responder) for this first exercise.
All times are from the Prometheus graph (Dec 14, 2026).

| Time | Event | Observation / source |
| --- | --- | --- |
| 03:55 | Fault injected | Sustained /boom traffic loop started (PowerShell loop, ~3 req/s) |
| 03:55 | First 5xx visible | Error ratio jumps from 0 to 0.15, above the 0.10 threshold (Prometheus graph) |
| 03:58 | Alert fired | `HighErrorRate` → FIRING, severity critical (Prometheus /alerts screenshot, value ~0.26) |
| 04:00 | Investigation | Error ratio peaks at 0.27; cause identified: the /boom traffic loop (TestController) |
| 04:04 | Mitigation | Traffic loop stopped (Ctrl+C) |
| 04:05 | Verification | Error ratio drops to 0; `HighErrorRate` returns to INACTIVE (Prometheus /alerts screenshot) |
| 04:06 | All-clear | Declared; both alerts INACTIVE, error-ratio panel flat at 0 (graph screenshot) |

Evidence kept for the demo video: Prometheus /alerts screenshots (FIRING and INACTIVE),
the error-ratio graph showing the full rise-and-recovery, and the query value 0.2183
above the 0.10 threshold.