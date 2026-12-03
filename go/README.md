# go (gin)

A [Gin](https://gin-gonic.com/) 1.12 web application (Go 1.27 image) with
optional SQL database support. Dependencies are vendored (`vendor/`) so the
image builds fully offline - no Go module proxy or mirror is required.

- Entry point: `main.go`
- Listens on port 80 (override with `PORT`)
- Health check: `GET /health`; DB status: `GET /db-status`

## Database (optional)

Set by the platform via `DATABASE_URL` (`mysql://...` or `postgresql://...`).
If unset, the app runs without a database. Drivers vendored: MySQL
(`go-sql-driver/mysql`, opened with `parseTime=true`) and PostgreSQL (`lib/pq`).

## Modules

There is no Go module mirror during the competition: only the modules in
`vendor/` are available offline. To add a dependency (with internet):
`go get <pkg>`, then `go mod vendor`, and commit `vendor/`.
