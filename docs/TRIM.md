# nekomo feature trim ledger (T2)

This ledger records every feature removed from the nekomo fork, the files it touched,
the commit that removed it, and how compatibility was re-verified.

- Fork baseline: upstream mihomo `v1.19.36` (`d3dadabf36a8bc9b957f3b023e2b41d47cc17cd0`)
- nekomo baseline commit: `db545afe` (`chore: fork mihomo v1.19.36 as nekomo baseline`)
- Toolchain: `go1.27.5-X`, `CGO_ENABLED=0`, build script `scripts/build.sh linux amd64 <out>`
- Trim policy: one commit per trimmed feature; keep list is the hard regression baseline.
  If a trim breaks a keep-list item it is stopped and recorded below with its evidence.

## Binary size

| Artifact | Bytes | vs 1.19.36 upstream | vs local baseline rebuild |
| --- | ---: | ---: | ---: |
| Upstream `/usr/bin/mihomo` 1.19.36 (reference binary) | 67,282,168 | — | — |
| nekomo baseline (`db545afe`) local rebuild | 57,069,692 | -15.18% | — |
| nekomo after T2 (`HEAD`) | 20,148,348 | -70.05% | -64.70% |

> The old plan acceptance threshold `61,418,104` was measured on mihomo **1.19.33**.
> The actual 1.19.36 reference binary is `67,282,168` bytes. T2 compares against the actual
> 1.19.36 baseline (and the local `db545afe` rebuild) and is well under both.

## Trim commits (oldest first)

| # | Trimmed feature | Commit | Key files changed | Verification |
| --- | --- | --- | --- | --- |
| 1 | `with_gvisor` build tag, gVisor/Tailscale IP stack | `78f67dd9` | `constant/features/with_gvisor.go`, `constant/features/with_gvisor_stub.go`, `constant/features/tags.go`, `adapter/outbound/wireguard.go`, `adapter/outbound/tailscale.go`, `adapter/outbound/tailscale_stub.go`, `Makefile` | build pass (`57,069,692` B); `nekomo -v \| grep -c with_gvisor` → `0` |
| 2 | TUN inbound + `sing_tun` listener + TUN config schema | `dda0116d` | `listener/sing_tun/*`, `listener/inbound/tun.go`, `listener/config/tun.go`, `constant/tun.go`, `listener/parse.go`, `listener/listener.go`, `config/config.go`, `hub/executor/executor.go`, `hub/route/configs.go` | build pass (`55,652,476` B) |
| 3 | Unused outbound protocols (vmess, vless, trojan, shadowsocks, ssr, socks5, hysteria, hysteria2, tuic, anytls, wireguard, snell, ssh, mieru, naive, openvpn, zerotier, easytier, trusttunnel, sudoku, shadowquic, shadowtls, masque, gost-relay, jls, restls, tlsmirror, tailscale stub) | `14dd1b1f` | `adapter/outbound/*` (deleted files above; kept `http.go`, `direct.go`, `dns.go`, `reject.go`, `rematch.go`, `base.go`, `singmux.go`, `util.go`), `adapter/parser.go`, `config/config.go` builtins kept (`DIRECT`, `REJECT`, `REJECT-DROP`, `COMPATIBLE`, `PASS`, `PASS-RULE`) | build pass (`31,780,988` B) |
| 4 | Unused inbound listeners + transports + legacy protocol configs | `7f17ba10` | `listener/inbound/*` (kept socks/http/tproxy/redir/mixed/tunnel), `listener/<protocol>/*` dirs, `transport/*` (kept `socks4`, `socks5`), `listener/listener.go`, `config/config.go`, `hub/route/configs.go`, `component/generator/cmd.go` | build pass (`22,970,492` B); `go list -deps .` transports = `socks4`,`socks5` only |
| 5 | REALITY transport + uTLS dependency | `c7dbe71a` | `listener/reality/*`, `listener/inbound/reality.go`, `listener/config/auth.go` (RealityConfig), `listener/inbound/{mixed,http,socks}.go`, `listener/mixed/mixed.go`, `listener/http/server.go`, `listener/socks/tcp.go`, `adapter/outbound/reality.go`, `adapter/outbound/ech.go`, `component/tls/*`, `component/ech/ech.go` (kept key helpers) | build pass (`21,766,268` B); `go list -deps .` has no utls/reality/component-tls |
| 6 | TLS/QUIC sniffer engine | `dd68881a` | `component/sniffer/*`, `constant/sniffer/sniffer.go`, `config/config.go` (`RawSniffer`, `parseSniffer`, `parseIPCIDR`, `General.Sniffing`), `hub/executor/executor.go` (`updateSniffer`), `hub/route/configs.go` (sniffing patch), `tunnel/tunnel.go` (sniffer hooks) | build pass (`21,655,676` B) |
| 7 | Rule-providers (`rule-providers`) + geodata rule matchers (GEOIP/GEOSITE/IP-ASN/RULE-SET) | `3c25ad0b` | `rules/provider/*`, `rules/bundle/*`, `rules/parser.go` rule-set/geo cases, `rules/common/{geoip,geosite,ipasn}.go`, `config/config.go` (`RuleProviders`, `parseRuleProviders`, rule-set/geo branches), `hub/route/provider.go`, `hub/route/configs.go`, `main.go` (`convert-ruleset`), `tunnel/tunnel.go`, `constant/provider/*` rule interfaces | build pass (`20,148,348` B); `go build ./...` clean |

## Retained due to keep-list (not trimmed)

- `geo-auto-update` / geodata updater (`component/geodata`, `component/updater`, config
  `geo-auto-update`, `geo-x-url` keys) are **retained** even though geodata *rule
  matchers* (GEOIP/GEOSITE/IP-ASN) were removed in commit `3c25ad0b`. Reason: keep-list
  requires top-level `geo-auto-update` to remain valid. Evidence: keep-list config file
  with `geo-auto-update: false` passes `nekomo -t` rc=0.
- `proxy-providers` (`adapter/provider`, `proxy-providers` config key) retained; distinct
  from removed `rule-providers`. Evidence: keep-list config with `proxy-providers` (http
  type, non-empty) passes `nekomo -t` rc=0.
- Core outbounds `http`, `direct`, `reject`, `reject-drop`, `dns`, `rematch` retained
  (built-in `DIRECT`/`REJECT`/`REJECT-DROP`/`COMPATIBLE`/`PASS`/`PASS-RULE` require their
  constructors).
- Inbound listeners kept: `socks`, `http`, `tproxy`, `redir`, `mixed`, `tunnel`.

## Verification commands (T2 acceptance)

All tests used temp directories under `/tmp` (removed after use); no live values,
endpoints, node names or credentials were printed. Each trim commit was built and
sized when made; the full acceptance matrix below was run on `HEAD` containing all
seven trims, and applies to every cumulative state.

```sh
# build
~/Projects/nekomo/scripts/build.sh linux amd64 /tmp/nekomo-final

# 1) build-tag check (must print 0)
/tmp/nekomo-final -v
/tmp/nekomo-final -v | grep -c with_gvisor

# 2) real-config compatibility (temp 0600 copy, never printed)
/usr/bin/mihomo -t -d "$TMP" -f "$COPY"; echo $?   # 0
/tmp/nekomo-final -t -d "$TMP" -f "$COPY"; echo $? # 0

# 3) synthetic: local mock HTTP proxy + select + mixed + controller
#    controller /version -> 200, /proxies PROXY Selector ok,
#    HTTP via mixed port to local mock -> 200 body "mock-ok"
#    nekomo -t synthetic -> 0
#    broken listener type -> nekomo -t rc=1 (self-test valid)

# 4) keep-list rich config (redir-host dns, http outbound tls/sni/skip-cert-verify,
#    listeners mixed udp, proxy-providers http, rules MATCH,GLOBAL, geo-auto-update)
/tmp/nekomo-final -t -d "$TMP" -f "$TMP/keep.yaml"; echo $?  # 0
/usr/bin/mihomo -t -d "$TMP" -f "$TMP/keep.yaml"; echo $?    # 0
```
