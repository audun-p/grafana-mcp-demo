# Ask for a dashboard, get a dashboard

**You describe the dashboard in plain words. An AI assistant builds it in Grafana for you.**

No metric names to look up, and no clicking around in the panel editor. Everything runs locally in Docker.

## How it works

```mermaid
flowchart LR
    you(["🧑 You<br/>write a prompt"])
    ai["🤖 AI assistant<br/>Claude Code"]
    mcp["🔌 Grafana MCP<br/>the assistant's hands in Grafana"]
    grafana["📊 Grafana<br/>shows the dashboard"]
    prom[("🗄️ Prometheus<br/>stores the metrics")]
    app["🐾 PetClinic<br/>demo web app"]
    load["🚦 Load generator<br/>fake users"]
    renderer["🖼️ Image renderer<br/>turns panels into images"]

    you -->|"Make a graph of<br/>incoming requests"| ai
    ai -->|"looks up metrics,<br/>tests queries,<br/>saves panels"| mcp
    mcp --> grafana
    grafana -->|"renders<br/>panels"| renderer
    mcp -.->|"image back to<br/>the assistant"| ai
    grafana -->|reads| prom
    load -->|traffic| app
    app -->|metrics| prom
    grafana -.->|"opens in<br/>your browser"| you
```

1. A **load generator** sends traffic to **PetClinic**, a small web app. Some requests fail on purpose.
2. **Prometheus** collects the app's metrics: traffic, errors, response times, CPU, memory and threads.
3. You write what you want to the **AI assistant**.
4. Through **Grafana MCP**, the assistant finds the metrics, tests the queries and saves the dashboard in **Grafana**.
   It can also render the panels as images to check its own work.
5. You open the dashboard in the browser, then ask for changes.

## Quick start

You need **Docker** and an **AI assistant that can use MCP servers**. The steps below use
[Claude Code](https://claude.com/claude-code). For Cursor, VS Code, Codex and others, see *Using another AI client*
further down.

Written for macOS. On Linux or Windows, ask your AI assistant to adapt the commands.

**1. Start everything**

```sh
docker compose up -d --build
```

The first build takes a few minutes.

**2. Start Claude Code in this folder**

```sh
claude
```

When asked, approve the `grafana` MCP server. To check the connection, type `/mcp`: it should say *connected*.

**3. Let the assistant explore the metrics first**

> Explore the metrics that exist for the PetClinic app and suggest, briefly, which graphs a best-practice dashboard
> for incoming traffic should have. Don't build anything yet.

The assistant comes back with a short plan, typically based on the RED method.

## Build the dashboard, prompt by prompt

These are the prompts used in the article, in order:

1. > Build it organized by the RED method: one row each for Rate, Errors and Duration, with a stat and a graph side by
   > side on each row. Leave out the per-URI latency panels, the table and saturation for now. To keep it readable, only
   > show /oups, /owners* and a total.
2. > Sum only the data that is shown.
3. > Add best-practice USE panels below RED.
4. > Harmonize the graphs and the overall visual style, for example line width, legends and colors. Use double line
   > thickness in graphs.

If a panel breaks when you select a single URI, paste the error into the assistant. For example:

> When I select a single URI, the panels fail with: `parse error: unknown escape sequence U+002F '/'`. Fix it in all
> panels.

Open the link the assistant gives you. Grafana is at http://localhost:13000, with login `admin` / `admin`.

Some changes are easier to show than to describe. Pictures work both ways:

- **The assistant looks:** it can render the dashboard as an image and check it.
  > Render the dashboard and tell me what looks inconsistent.
- **You show:** take a screenshot (⌘⇧4) and paste it into Claude Code with **Ctrl+V** (not ⌘V),
  or drag the image file into the terminal. Circle or mark what you mean.
  > Make this panel look like the one in the screenshot.

> **RED** shows how the service feels to users: **R**ate, **E**rrors, **D**uration.
> **USE** shows how the resources are doing: **U**tilization, **S**aturation, **E**rrors.

The house rules for the assistant are in [`AGENTS.md`](AGENTS.md). For example: test every query before using it,
and only change what you ask for.

## Good to know

<details>
<summary><b>Addresses and ports</b></summary>

| What        | Address                        |
|-------------|--------------------------------|
| Grafana     | http://localhost:13000 (admin / admin) |
| PetClinic   | http://localhost:18080         |
| Prometheus  | http://localhost:19090         |
| Grafana MCP | http://localhost:18000/mcp     |

If a port is already taken, copy `.env.example` to `.env` and change it there. If you change `GRAFANA_MCP_PORT`,
also run `export GRAFANA_MCP_PORT=<port>` before you start `claude`.

</details>

<details>
<summary><b>Using another AI client</b> (Cursor, VS Code, Codex, …)</summary>

Any client that can connect to an MCP server over HTTP works. Point it at `http://localhost:18000/mcp`.
No token is needed.

| Client | How |
|--------|-----|
| VS Code (Copilot) | `.vscode/mcp.json`: `{"servers": {"grafana": {"type": "http", "url": "http://localhost:18000/mcp"}}}` |
| Cursor | `.cursor/mcp.json`: `{"mcpServers": {"grafana": {"url": "http://localhost:18000/mcp"}}}` |
| Claude Desktop | via a bridge: `"command": "npx", "args": ["mcp-remote", "http://localhost:18000/mcp"]` |
| Codex CLI, Gemini CLI, … | add an HTTP MCP server with the address above |

If your client doesn't read `AGENTS.md`, paste its contents into your first prompt.
Web chats (claude.ai, ChatGPT) can't reach `localhost`. Use a desktop or terminal client.

</details>

<details>
<summary><b>Troubleshooting</b></summary>

- **The build fails with certificate errors.** This happens behind a corporate proxy. Put your company's CA
  certificate as a `.pem` file in `petclinic/certs/` and build again.
- **`/mcp` doesn't show `grafana`.** Check that the stack is running (`docker compose ps`), and start `claude`
  from this folder.
- **Gaps in the graphs.** This is normal after a restart.

</details>

<details>
<summary><b>What's inside</b></summary>

| Service       | Role |
|---------------|------|
| `petclinic`   | [Spring PetClinic](https://github.com/spring-projects/spring-petclinic) with Prometheus metrics. Limited to 1 CPU / 512 MiB, like a Kubernetes pod. |
| `loadgen`     | Simulated users: varying load, some 404s and 500s, and now and then an "incident". |
| `prometheus`  | Collects all metrics every 5 seconds. |
| `grafana`     | Starts empty, with only the Prometheus data source. The assistant makes the dashboards. |
| `renderer`    | Turns panels into images, so the assistant can check its work. |
| `grafana-mcp` | Lets the assistant read from and write to Grafana. |

All versions are pinned in `compose.yaml` and `petclinic/Dockerfile`, so the demo works the same when cloned later.

</details>

## Stop

```sh
docker compose down      # stop, keep the dashboards
docker compose down -v   # stop and delete everything
```
