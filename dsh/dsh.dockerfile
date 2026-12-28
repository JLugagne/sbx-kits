# syntax=docker/dockerfile:1
#
# Content recipe for the dsh workload kit.
#
# Extends the generic "shell" sandbox template (Ubuntu-based, non-root
# "agent" user at UID 1000, passwordless sudo, /home/agent home) since
# DeepSeek Harness (dsh) is not one of sbx's built-in agent variants.
FROM docker/sandbox-templates:shell AS build

# --- Node.js (dsh requires Node.js >= 20) --------------------------------
USER root
RUN apt-get update \
    && apt-get install -y --no-install-recommends curl ca-certificates \
    && curl -fsSL https://deb.nodesource.com/setup_lts.x | bash - \
    && apt-get install -y --no-install-recommends nodejs \
    && rm -rf /var/lib/apt/lists/*

# --- DeepSeek Harness (dsh) ------------------------------------------------
RUN npm install -g @deepseek-ai/dsh

# --- Disable telemetry at the image level ---------------------------------
# DSH_TELEMETRY_DISABLED: any non-empty value (even "0"/"false") is an
#   authoritative hard opt-out — wins over DSH_TELEMETRY_MODE and any
#   project-level .env loaded later.
# DSH_TELEMETRY_MODE=DISABLED: explicit belt-and-suspenders, in case
#   DSH_TELEMETRY_DISABLED is ever unset at runtime.
# The kit's descriptor also denies the telemetry collector's domain at the
# network layer (network-policy@1 runtime deny), so this is defense in depth,
# not the only guardrail.
ENV DSH_TELEMETRY_DISABLED=1 \
    DSH_TELEMETRY_MODE=DISABLED

# --- Kit files -------------------------------------------------------------
# v2 staged files/ into the sandbox at create; in v3 the kit and the image are
# one artifact, so the relay script is baked into the image at the same path.
COPY --chown=agent:agent files/home/ /home/agent/

LABEL com.docker.sandboxes.flavor=dsh

USER agent
RUN mkdir -p /home/agent/workspace
WORKDIR /home/agent/workspace

# v2's sandbox.entrypoint and sandbox.command.default.
ENTRYPOINT ["dsh", "--profile", "web"]
CMD ["--no-open"]
