# t3code-cloudflare-access

Self-hosted remote access for [T3 Code](https://github.com/pingdotgg/t3code) through your own
Cloudflare Tunnel and Cloudflare Access. It replaces the hosted T3 Connect relay with resources in
your Cloudflare account, so no third-party control plane sits between your devices and your
machine.

This repository ships three things:

| Artifact | Purpose |
| --- | --- |
| [`terraform/`](./terraform) | Terraform module that creates the tunnel, DNS record, and Access application. |
| [`patches/t3code-cloudflare-access.patch`](./patches/t3code-cloudflare-access.patch) | Patch to upstream T3 Code that adds `t3 connect access`. |
| [Releases](https://github.com/HikaruEgashira/t3code-cloudflare-access/releases) | Patched `t3` CLI archives, built and attested by GitHub Actions. |

## How it works

```
browser ──HTTPS──▶ Cloudflare edge ──(Access: SSO)──▶ Cloudflare Tunnel ──▶ cloudflared on host ──▶ http://127.0.0.1:<port> (t3)
```

1. Terraform creates a locally configured tunnel (`config_src = "local"`), a proxied CNAME for your
   hostname, and an Access application whose policy admits only the identities you list.
2. `t3 connect access enable` stores the tunnel token in the server's secret store (mode `0600`).
3. On start, the server runs `cloudflared tunnel run --url http://127.0.0.1:<port>`, with the token
   passed through the environment. The connector can reach only this server's loopback listener.
4. Cloudflare Access authenticates each request at the edge. Behind it, T3 Code still requires its
   own pairing token and session, so a valid Access login alone grants nothing.

The hosted relay, Clerk, and the T3 Connect account are not used.

## Requirements

- A Cloudflare account with a zone for the hostname and Zero Trust enabled (the free plan works).
- An API token with **Account › Cloudflare Tunnel: Edit**, **Account › Access: Apps and Policies:
  Edit**, and **Zone › DNS: Edit**. Add **Account › Access: Service Tokens: Edit** if you set
  `create_service_token`.
- Terraform 1.6 or later.
- A host running macOS (arm64) or Linux (x64, arm64).

## Set up

### 1. Provision Cloudflare

```hcl
module "t3code" {
  source = "github.com/HikaruEgashira/t3code-cloudflare-access//terraform?ref=v0.1.11"

  account_id     = "<account id>"
  zone_id        = "<zone id>"
  hostname       = "t3.example.com"
  allowed_emails = ["you@example.com"]
}

output "tunnel_token" {
  value     = module.t3code.tunnel_token
  sensitive = true
}
```

```sh
export CLOUDFLARE_API_TOKEN=...
terraform init && terraform apply
(umask 077 && terraform output -raw tunnel_token > ~/.t3-tunnel-token)
```

See [`terraform/README.md`](./terraform/README.md) for every input and output.

### 2. Install the patched CLI

```sh
version=0.1.11
platform=darwin-arm64   # or linux-x64, linux-arm64
gh release download "v$version" -R HikaruEgashira/t3code-cloudflare-access \
  -p "t3-$version-$platform.tar.gz" -p SHA256SUMS
sha256sum --ignore-missing -c SHA256SUMS
gh attestation verify "t3-$version-$platform.tar.gz" -R HikaruEgashira/t3code-cloudflare-access
tar -xzf "t3-$version-$platform.tar.gz"
"./t3-$version-$platform/t3" install
```

### 3. Enable the tunnel

```sh
t3 connect access enable --hostname t3.example.com --token-file ~/.t3-tunnel-token
rm ~/.t3-tunnel-token
t3 service restart        # or start the server with `t3 serve`
t3 connect access status
```

The token can also come from `T3CODE_CLOUDFLARE_TUNNEL_TOKEN`. It is never accepted as a command-line
argument, because arguments are visible to other users through the process list.

### 4. Pair a device

```sh
t3 pair --cloudflare-access
```

Open the printed link in a browser on the other device. Cloudflare Access asks you to sign in, then
T3 Code pairs the browser. The pairing token expires after five minutes and works once.

To turn the tunnel off, run `t3 connect access disable` and restart the server.

## Updates

The patch points `t3 update` and automatic server updates at this repository's releases, so an
update never silently replaces the patched build with an upstream one. Releases are tagged with the
upstream version they patch (`v0.1.11` patches upstream `v0.1.11`). Until a matching release exists
here, an update to a newer upstream version fails and the current build keeps running.

## Limitations

- The T3 Code desktop and mobile apps cannot complete a Cloudflare Access login, so pair them over
  the LAN or Tailscale instead. Browsers work.
- Windows hosts and Intel Macs are not built. Upstream does not ship Intel Mac CLI archives either.
- T3 Connect features that depend on the relay (push notifications, Live Activities, webhook
  holding) are unavailable in this build.

## Build from source

```sh
scripts/apply-patch.sh ./t3code     # clone upstream at the pinned commit and apply the patch
scripts/build.sh ./dist             # build and smoke-test the archive for this host
```

`scripts/build.sh` needs git, cargo, and [Vite+](https://viteplus.dev) (`vp`), which provides the
Node.js version upstream pins. [`UPSTREAM`](./UPSTREAM) records the upstream tag and commit.

## Release

Pushing a tag `v<UPSTREAM_VERSION>` runs [`release.yml`](./.github/workflows/release.yml). It builds
each archive on its native runner, smoke-tests it, attests build provenance, and creates the GitHub
release with `SHA256SUMS`, the patch, and a tarball of the Terraform module.

To follow a new upstream release, update `UPSTREAM`, rebase the patch, and push the new tag.

## License

MIT. T3 Code is © its authors under the MIT license.
