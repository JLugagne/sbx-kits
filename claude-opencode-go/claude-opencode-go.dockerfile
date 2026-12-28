# syntax=docker/dockerfile:1

# Overlay recipe for the claude-opencode-go mixin.
#
# The whole kit is environment variables plus the credential/network
# declarations in the descriptor. Variables ride in a profile.d drop-in so
# they override whatever the composed claude workload sets at login-shell
# start instead of colliding with its image ENV in composition.
FROM docker/sandbox-templates:shell-docker AS build

# The descriptor's `model` arg, fanned out over all four Claude Code model
# aliases so the default Sonnet/Opus/Haiku/sub-agent picks all land on the
# chosen OpenCode Go model.
ARG MODEL

USER root
RUN mkdir -p /out/etc/profile.d \
 && printf '%s\n' \
      'export ANTHROPIC_BASE_URL="https://opencode.ai/zen/go"' \
      'export ANTHROPIC_AUTH_TOKEN=""' \
      "export ANTHROPIC_DEFAULT_OPUS_MODEL='${MODEL}'" \
      "export ANTHROPIC_DEFAULT_SONNET_MODEL='${MODEL}'" \
      "export ANTHROPIC_DEFAULT_HAIKU_MODEL='${MODEL}'" \
      "export CLAUDE_CODE_SUBAGENT_MODEL='${MODEL}'" \
      > /out/etc/profile.d/claude-opencode-go-env.sh

# The overlay: six exports, landing on any base.
FROM scratch
COPY --from=build /out /
