# Load test

Run at 2026-12-26T04:34:16.159Z against a locally booted API with a real Postgres.
Endpoints rotate: `/health`, `/client/home` (real queries), `/catalogue/meta` (cached).

| Target req/s | Requests | p50 ms | p95 ms | p99 ms | Errors % |
| --- | --- | --- | --- | --- | --- |
| 20 | 200 | 2 | 12 | 16 | 0 |
| 50 | 500 | 1 | 6 | 11 | 0 |

Sample errors: none

What this does not show: one instance, one database, no network latency, no TLS, and no
concurrency from real users. It is a floor for this machine, not a capacity claim for Render.
