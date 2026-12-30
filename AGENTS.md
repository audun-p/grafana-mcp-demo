# Demo: an AI assistant builds Grafana dashboards via Grafana MCP

Environment (docker compose): PetClinic (Spring Boot) → Prometheus → Grafana. Host ports are configurable in `.env`
(see `.env.example`); defaults: Grafana http://localhost:13000 (admin/admin), Grafana MCP http://localhost:18000/mcp.
If `.env` sets `GRAFANA_PORT`, use that port in links instead. Prometheus datasource uid: `prometheus`. Scrape job: `petclinic`.
PetClinic is limited to 1 CPU / 512 MiB in `compose.yaml`. The JVM sees these limits.

## When creating or changing dashboards
- Use Grafana MCP. Explore metrics/labels before proposing panels – don't guess metric names.
- Run every PromQL query against the datasource before adding it to a panel. If data is missing, say so – don't make it up.
- Test panels that use variables with a specific value selected (for example a single URI), not only with All.
- Put dashboards in the **Demo** folder (create it if needed). Keep the same UID when changing a dashboard.
- Make targeted changes: only touch the panels the user asks about.
- Consistency across panels: correct units (reqps, s/ms, percent, bytes), short legends (`{{uri}}`, `{{status}}`),
  `$__rate_interval` in rate(), dashboard variables for `application`/`uri` where it makes sense.
- Finish with a link to the dashboard (http://localhost:<GRAFANA_PORT>/d/<uid>) and a short summary of what each panel shows.
