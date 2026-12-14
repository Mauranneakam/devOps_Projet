# SLO — Workshop API

## Definition

| Indicator | Objective | Window | PromQL |
| --- | --- | --- | --- |
| Availability | 99.9 % of requests served without a 5xx error | 30 days | `1 - (sum(increase(http_server_requests_seconds_count{status=~"5.."}[30d])) / sum(increase(http_server_requests_seconds_count[30d])))` |
| Latency (secondary) | p95 below 500 ms | rolling | `histogram_quantile(0.95, sum by (le) (rate(http_server_requests_seconds_bucket[5m])))` |

## Error budget

0.1 % of requests may fail over a 30-day window, i.e. about **43 minutes** of
accumulated failure per month. Every incident consumes this budget. When the budget
reaches zero, feature deployments are frozen in favour of reliability work.

## Verification query

```promql
(1 - (
  sum(increase(http_server_requests_seconds_count{status=~"5.."}[30d]))
  / sum(increase(http_server_requests_seconds_count[30d]))
)) * 100