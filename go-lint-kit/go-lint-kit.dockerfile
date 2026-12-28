# syntax=docker/dockerfile:1

# Overlay recipe for the go-lint-kit mixin.
#
# Everything is installed at build time into /out and shipped as a scratch
# overlay, so sandbox create does not have to download a toolchain or run
# `go install`. The tools land in /usr/local (on every base's PATH) and no
# files under /home/agent are shipped, keeping the overlay safe for any base.
FROM docker/sandbox-templates:shell-docker AS build
ARG TARGETARCH

USER root
RUN set -eu; \
    arch="${TARGETARCH:-$(dpkg --print-architecture)}"; \
    case "$arch" in \
      amd64) goarch=amd64 ;; \
      arm64) goarch=arm64 ;; \
      *) echo "go-lint-kit: unsupported architecture: $arch" >&2; exit 1 ;; \
    esac; \
    go_version="$(curl -fsSL 'https://go.dev/VERSION?m=text' | head -n1)"; \
    curl -fsSL "https://go.dev/dl/${go_version}.linux-${goarch}.tar.gz" -o /tmp/go.tgz; \
    mkdir -p /out/usr/local/bin /out/etc/profile.d; \
    tar -C /out/usr/local -xzf /tmp/go.tgz; \
    rm -f /tmp/go.tgz; \
    ln -s /usr/local/go/bin/go /out/usr/local/bin/go; \
    ln -s /usr/local/go/bin/gofmt /out/usr/local/bin/gofmt; \
    export GOROOT=/out/usr/local/go; \
    export GOBIN=/out/usr/local/bin; \
    export PATH="/out/usr/local/go/bin:$PATH"; \
    /out/usr/local/go/bin/go version; \
    go install github.com/golangci/golangci-lint/v2/cmd/golangci-lint@latest; \
    go install github.com/fe3dback/go-arch-lint@latest; \
    go install github.com/JLugagne/fmpath@latest; \
    INSTALL_DIR=/out/usr/local/bin sh -c 'curl -fsSL https://raw.githubusercontent.com/JLugagne/go-surgeon/main/install.sh | sh'; \
    printf '%s\n' \
      'export GOPATH="${GOPATH:-/home/agent/go}"' \
      'export PATH="$PATH:/usr/local/go/bin:/home/agent/go/bin"' \
      > /out/etc/profile.d/go-lint-kit-env.sh

# The overlay: the Go toolchain, the four tools and GOPATH/PATH exports.
FROM scratch
COPY --from=build /out /
