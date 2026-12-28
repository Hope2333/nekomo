# Reproducible builds

## Toolchain

- Go: `go1.27.5-X:nodwarf5 linux/amd64` (`/usr/bin/go`) — the local toolchain used for the
  baseline build. (`go.mod` declares `go 1.20`; no toolchain download was needed.)
- Build tags: none (the upstream `with_gvisor` tag is not used by the baseline build).

## Build command

```sh
bash scripts/build.sh linux amd64 /tmp/nekomo-baseline
```

`scripts/build.sh` fixes:

- `CGO_ENABLED=0`
- `-trimpath`
- `-buildvcs=false`
- `-ldflags "-s -w -buildid= -X github.com/metacubex/mihomo/constant.Version=1.19.36"`
- explicit `GOOS` / `GOARCH`, `GOFLAGS=`, `GOTOOLCHAIN=local`
- logs `go env GOVERSION` and the build tags used

Note: module downloads need network access (this machine uses `HTTPS_PROXY=http://127.0.0.1:7890` for
`proxy.golang.org`); once the module cache is warm the build is offline and reproducible.

The script also supports `scripts/build.sh all` (six targets into `dist/` + `dist/SHA256SUMS`).

## Baseline build verification (linux/amd64)

Two consecutive builds from the same tree:

| build | sha256 | size |
|---|---|---|
| 1 | `4a248558b0452dc7543def843e1a906265526ca8d9e52c02f2f49601f3b6ff6f` | 57,069,692 bytes |
| 2 | `4a248558b0452dc7543def843e1a906265526ca8d9e52c02f2f49601f3b6ff6f` | 57,069,692 bytes |

`/tmp/nekomo-baseline -v | head -1`:

```
Mihomo Meta 1.19.36 linux amd64 with go1.27.5-X:nodwarf5 unknown time
```

(Baseline has no build tags, so no `Use tags:` line is printed.)

## Upstream release binary (comparison only)

Upstream baseline commit: `d3dadabf36a8bc9b957f3b023e2b41d47cc17cd0` (tag `v1.19.36`).

The upstream mihomo v1.19.36 release binary installed at `/usr/bin/mihomo` has sha256
`31079118bf793d0f6e31cbff33a5cdb645909e1818bc5db47a3d583a132aa001` (67,282,168 bytes,
`Use tags: with_gvisor`). nekomo does not aim to match this hash; it is recorded only as a
reference point for later size/trim comparisons.
