
---

# Loki log queries

The API writes structured JSON logs to stdout; Promtail ships them to Loki.
In Grafana: **Explore → Loki**, paste a query.

| Goal | LogQL query |
| --- | --- |
| All application logs | `{namespace="dev"}` |
| Lines containing ERROR | `{namespace="dev"} |= "ERROR"` |
| Errors filtered on the JSON field `level` | `{namespace="dev"} \| json \| level="ERROR"` |
| Log volume per level (5 min) | `sum by (level) (count_over_time({namespace="dev"} \| json [5m]))` |

If the first query returns nothing, open a log line in Explore to check its labels
and adjust the selector.