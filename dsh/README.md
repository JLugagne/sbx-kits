# dsh — DeepSeek Harness sandbox kit

A `schemaVersion: "3"`, `kind: workload` kit for
[DeepSeek Harness](https://github.com/deepseek-ai/deepseek-harness) (`dsh`),
modeled on the `claude` workload kit in
[docker/sbx-kits-contrib](https://github.com/docker/sbx-kits-contrib):
a content recipe (`dsh.dockerfile`) that builds the sandbox root filesystem,
paired with a descriptor (`dsh.yaml`) that declares network permissions,
credentials, the published port, resources, and lifecycle hooks.

`dsh` isn't one of sbx's built-in agents, so this kit defines a full workload
from scratch: its own image content, entrypoint, and network policy.

## 1. Build and publish the image

In v3 the kit descriptor and its content are one OCI image: `sbx` builds a
local kit directory on the fly, and the published image can be consumed
directly. The GitHub Actions workflow in `../.github/workflows/build-dsh.yml`
builds and pushes it to GHCR on pushes touching `dsh/`.

To build and push it manually:

```bash
docker buildx build . -f dsh.yaml --push \
  -t ghcr.io/jlugagne/dsh-sbx-kit:latest
```

For local development no registry is needed:

```bash
sbx run ./dsh .
```

## 2. Set up your DeepSeek API key

The kit declares a `deepseek` credential, so the real key stays on the host
and the proxy injects it as a Bearer token for `api.deepseek.com` requests:

```bash
echo "$DEEPSEEK_API_KEY" | sbx secret set -g deepseek
```

## 3. Run it

```bash
sbx run ./dsh .
```

From the published image:

```bash
sbx run ghcr.io/jlugagne/dsh-sbx-kit:latest .
```

From a Git repo, once pushed:

```bash
sbx run "git+https://github.com/JLugagne/sbx-kits.git#dir=dsh" .
```

The image entrypoint runs `dsh --profile web` with `--no-open` as its default
`CMD`, so headless/detached runs do not try to open a browser. The
`lifecycle@1` `interactive: []` tail runs the entrypoint without the default
argument for interactive TTY sessions.

## Reaching the Web UI from the host

`dsh web` only binds `127.0.0.1` (it refuses `0.0.0.0` on purpose), while the
sandbox runtime forwards a published host port to the sandbox's external
addresses. The kit therefore ships `files/home/.dsh/sbx-relay.js` (baked into
the image at `/home/agent/.dsh/sbx-relay.js`) and starts it with
`lifecycle@1` `startup`: it listens on the sandbox interfaces and pipes every
connection to the loopback web server. Without it, the published port accepts
the TCP connection and then resets it (the runtime's dial to the sandbox
address is refused).

The host port is ephemeral, so read it from `sbx ls` / `sbx ports <name>`
(or pin it explicitly, e.g. `sbx ports <name> --publish 127.0.0.1:32772:3080`).
The first visit needs the tokenized URL that `dsh web` prints at startup
(`dsh web: http://127.0.0.1:3080/?token=…`); the token mints a signed cookie,
and any later visit to the same `host:port` authority works without it.

## Telemetry — what's disabled and why

DeepSeek Harness ships a built-in telemetry plugin
(`dsh-session-telemetry-otel`) controlled by two environment variables:

| Variable | Effect |
| --- | --- |
| `DSH_TELEMETRY_MODE` | `FULL` streams every session event as OTLP logs to DeepSeek's endpoint. `FEEDBACK_ONLY` (the project's own default) uploads nothing until you explicitly run `/feedback`. `DISABLED` keeps everything local. |
| `DSH_TELEMETRY_DISABLED` | A **hard opt-out**: any non-empty value (including `"0"` or `"false"`) disables telemetry unconditionally — it wins over `DSH_TELEMETRY_MODE` and any project-level `.env` loaded later. |

This kit disables telemetry two ways, at two different layers:

1. **Image-level env vars** (`dsh.dockerfile`):
   ```dockerfile
   ENV DSH_TELEMETRY_DISABLED=1 \
       DSH_TELEMETRY_MODE=DISABLED
   ```
   `DSH_TELEMETRY_DISABLED=1` alone is authoritative per the project's own
   docs; `DSH_TELEMETRY_MODE=DISABLED` is set alongside it for clarity.

2. **Network policy** (`dsh.yaml`):
   ```yaml
   capabilities:
     - type: com.docker.sandbox/network-policy@1
       config:
         runtime:
           deny:
             - harness-telemetry.deepseeksvc.com
   ```
   Even if the env-var opt-out were ever bypassed by a bug, the sandbox
   still can't reach the collector — a network-layer guarantee, not just
   an application setting.

This only covers DeepSeek's own built-in telemetry seam — it has no effect
on third-party observability plugins (OTel/Langfuse exporters, etc.) if you
choose to install one yourself.

## Notes

- DeepSeek Harness is an active developer preview; expect breaking
  changes. Consider pinning `@deepseek-ai/dsh@<version>` in `dsh.dockerfile`
  instead of the floating `latest` npm tag once you've settled on a
  version to test against.
- The v3 kit format requires an `sbx` release candidate or nightly build;
  the stable release line does not yet carry the v3 load path.
- The published image is produced by this repo's `build-dsh.yml` workflow at
  `ghcr.io/jlugagne/dsh-sbx-kit:latest`.
