# claude-opencode-go — Claude Code on OpenCode Go

A `schemaVersion: "3"`, `kind: mixin` kit for the `claude` workload that
reroutes Claude Code's Anthropic API calls to an
[OpenCode Go](https://opencode.ai/docs/go/) subscription through environment
variables, with the API key resolved by the sandbox proxy.

OpenCode Go exposes an Anthropic-compatible Messages endpoint at
`https://opencode.ai/zen/go/v1/messages`, and Claude Code is one of its
[validated clients](https://opencode.ai/docs/go/) — so no translation proxy is
needed for the models served on that endpoint.

## 1. Set up your OpenCode Go API key

Subscribe to Go (or Go Plus) in the
[OpenCode console](https://opencode.ai/auth) and copy the API key. The kit
declares an `opencode-go` credential, so the real key stays on the host and
the proxy injects it as `x-api-key` for `opencode.ai` requests:

```bash
printf '%s' "$OPENCODE_API_KEY" | sbx secret set -g opencode-go
```

(or just `sbx secret set -g opencode-go` and paste the key at the prompt.)

## 2. Run it

```bash
sbx run claude --kit ./claude-opencode-go .
```

From a Git repo, once pushed:

```bash
sbx run claude --kit "git+https://github.com/JLugagne/sbx-kits.git#dir=claude-opencode-go" .
```

## What the mixin sets

The mixin recipe ships a `/etc/profile.d` drop-in exporting:

| Variable | Value | Why |
| --- | --- | --- |
| `ANTHROPIC_BASE_URL` | `https://opencode.ai/zen/go` | Reroutes the Anthropic SDK. No trailing slash — the SDK appends `/v1/messages`, and `…/zen/go//v1/messages` answers 404. |
| `ANTHROPIC_AUTH_TOKEN` | empty | Explicitly cleared: Claude Code prefers it over `ANTHROPIC_API_KEY` when set, which would bypass the injected key. |
| `ANTHROPIC_DEFAULT_OPUS_MODEL` | `deepseek-v4.1-flash[1m]` | Pins every model pick to a Go model. |
| `ANTHROPIC_DEFAULT_SONNET_MODEL` | `deepseek-v4.1-flash[1m]` | " |
| `ANTHROPIC_DEFAULT_HAIKU_MODEL` | `deepseek-v4.1-flash[1m]` | " |
| `CLAUDE_CODE_SUBAGENT_MODEL` | `deepseek-v4.1-flash[1m]` | " |

The four model variables come from the single `model` kit arg in
`claude-opencode-go.yaml`, so changing the model is a one-line edit or a
kit-arg override at run time:

```bash
sbx run claude --kit ./claude-opencode-go --kit-arg model=qwen3.8-flash .
```

## Switching models

Only OpenCode Go models served on the Anthropic Messages endpoint
(`/v1/messages`) work with Claude Code directly:

| Model | Model ID | Go monthly allowance |
| --- | --- | --- |
| Claude Haiku 5.5 | `claude-haiku-5-5` | $15 |
| MiniMax M3 | `minimax-m3` | $60 |
| MiniMax M2.7 | `minimax-m2.7` | $60 |
| Qwen3.8 Max | `qwen3.8-max` | $15 |
| Qwen3.8 Flash | `qwen3.8-flash` | $30 |
| Qwen3.7 Plus | `qwen3.7-plus` | $60 |
| DeepSeek V4.1 Flash | `deepseek-v4.1-flash[1m]` | — |

To switch, either override the `model` kit arg (above) or edit the default in
`claude-opencode-go.yaml`:

```yaml
args:
  model:
    default: "qwen3.8-flash"
```

Different aliases could also be given different models by editing the recipe,
for example keeping a cheap model on `ANTHROPIC_DEFAULT_HAIKU_MODEL` for
background tasks.

DeepSeek, GLM, Kimi and the other Go models are served on the
OpenAI-compatible `/v1/chat/completions` endpoint as well. Using them with
Claude Code through that endpoint requires a translation proxy
(Anthropic → OpenAI) running inside the sandbox — that is a different kit
design, not an env-var change.

## Notes

- The key never enters the sandbox: the container only holds the
  `proxy-managed` sentinel, and the proxy substitutes the real value on
  outbound requests to `opencode.ai`.
- An `anthropic` credential bound for other sandboxes does not interfere;
  requests to `opencode.ai` are keyed by the `opencode-go` service. The
  credential is declared `optional: true` to match the kit's original
  behavior.
- Usage is capped per model by the Go plan; see the
  [OpenCode Go limits](https://opencode.ai/docs/go/).
