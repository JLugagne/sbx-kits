# go-lint-kit

An sbx `schemaVersion: "3"` mixin kit (Docker Sandboxes) that adds to an agent:

- **Go** — latest toolchain, installed into `/usr/local/go` with `go`/`gofmt` on `PATH`
- **[golangci-lint](https://golangci-lint.run/)** — Go meta-linter
- **[go-arch-lint](https://github.com/fe3dback/go-arch-lint)** — architecture linter (import rules)
- **[go-surgeon](https://github.com/JLugagne/go-surgeon)** — Go code surgery tool
- **[fmpath](https://github.com/JLugagne/fmpath)** — Go path helper

## Usage

Locally:

    sbx run claude --kit ./go-lint-kit .

From a Git repo (once pushed to GitHub):

    sbx run claude --kit "git+https://github.com/JLugagne/sbx-kits.git#dir=go-lint-kit" .

Pin a tag/commit for production use:

    sbx run claude --kit "git+https://github.com/JLugagne/sbx-kits.git#ref=v1.0.0&dir=go-lint-kit" .

## Extending a specific agent

This kit is a generic `mixin`, so it composes onto any workload or built-in
agent:

    sbx run <workload> --kit ./go-lint-kit .

It does not require a particular agent. If a mixin needs a specific base,
declare it with `requires: ["<name>"]` in `go-lint-kit.yaml`.

## Testing the kit

Build (which also validates the descriptor against the v3 frontend):

    cd go-lint-kit
    docker buildx build . -f go-lint-kit.yaml --output type=cacheonly

Inspect the resolved declarations:

    sbx kit inspect ./go-lint-kit

Run it composed onto an agent:

    sbx run claude --kit ./go-lint-kit .

The v3 kit format requires an `sbx` release candidate or nightly build; the
stable release line does not yet carry the v3 load path.

## Notes

- Everything is installed at image build time by `go-lint-kit.dockerfile` into
  a scratch overlay, so sandbox creation does not download a toolchain or run
  `go install`. `go` and `gofmt` are symlinked into `/usr/local/bin`, and a
  `/etc/profile.d` drop-in exports `GOPATH=/home/agent/go` (default) and appends
  `/usr/local/go/bin` and `/home/agent/go/bin` to `PATH`.
- `network-policy@1` keeps the runtime hosts a Go developer needs (`go.dev`,
  `dl.google.com`, the module proxy/checksum hosts), because `go get` and
  toolchain downloads happen in the running sandbox. Install-phase network
  policy is absent because there are no create-time install hooks.
- The recipe fetches the latest Go and tool releases at build time; the
  `version: "1.0.0"` in the descriptor is the kit's own release number, not
  any installed tool's version.
