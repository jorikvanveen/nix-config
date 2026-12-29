# Homelab WireGuard access

The homelab uses `wg0`, address `10.66.66.1/24`, and UDP port `51820`.
Only these Caddy hosts stay public:

- `seerr.jorik-dev.com` (Seerr)
- `j.jorik-dev.com` (Jellyfin)
- `vw.jorik-dev.com` (Vaultwarden)
- `bitwarden.tobeqz-on.top` (Vaultwarden)
- `atuin.jorik-dev.com` (Atuin)
- `tutorials.jorik-dev.com` (Tutorials)

All host definitions live in `nixos-installs/modules/services/caddy.nix`, under
public and private sections. Each private host contains its own `@wireguard`
matcher and `handle` blocks. Websites, webhooks, Matrix, ntfy, and application
APIs are currently in the private section.
These matchers allow the VPN subnet `10.66.66.0/24` and local connections from
IPv4 loopback `127.0.0.0/8` or IPv6 loopback `::1`.
Caddy still handles public certificate challenges and HTTP-to-HTTPS redirects.
Public HTTP(S) reaches the origin only through Cloudflare. The IPv4 and IPv6
ranges in `nixos-installs/modules/cloudflare-ips.nix` are shared by the nftables
allowlist and Caddy's trusted proxy configuration. WireGuard and loopback access
remain available directly. Public application proxies set `X-Forwarded-For` and
`X-Real-IP` to Caddy's resolved client IP, trusting `CF-Connecting-IP` only from
Cloudflare peers and replacing any client-supplied forwarding chain.

To make a host private, copy the matcher and both `handle` blocks from another
private host, putting its existing directives inside `handle @wireguard`.
To make it public, remove that wrapper and keep its service directives. Use the
`publicReverseProxy` helper, or import `upstream-client-ip` inside a custom
`reverse_proxy` block, to forward the visitor IP safely.
Also add or remove the host's explicit `host-record` and `local` DNS entries in
`nixos-installs/modules/wireguard.nix`. New hosts need an explicit access rule;
there is no automatic wrapping or host discovery.

During bootstrap, public TCP ports are 22 (SSH) and 54345 (BitTorrent peers).
TCP ports 80 and 443 accept only Cloudflare sources; direct public UDP 443 is
closed. Allowed UDP ports are 5353 (mDNS discovery), 51820
(WireGuard), and 54345 (BitTorrent peers). mDNS remains available for `.local`
name discovery on the LAN. SSH temporarily stays reachable over the LAN/public address
so you can complete setup remotely. Close non-VPN SSH using the steps below
after confirming the VPN works. Syncthing and Minecraft require WireGuard.
Service backend ports are blocked externally; use Caddy for web UIs. The qBittorrent UI stays
on loopback behind its VPN/loopback-restricted Caddy host; torrent peer connections stay public.
Syncthing discovery and relays are disabled on the server; configure other
devices with `tcp://10.66.66.1:22000` as the homelab's address and connect their
VPN first. Outbound downloads still use the server's normal internet connection.

All hosts built with `makeOsConfig` allow T3 Code on TCP port `3773` through
WireGuard interfaces with an address in `10.66.66.0/24`. Declare the address in
`networking.wg-quick.interfaces.<name>.address` or
`networking.wireguard.interfaces.<name>.ips` to inherit the rule. T3 must also
listen on the host's VPN address for other peers to connect.

### T3 Code over HTTPS

Use these HTTPS addresses in T3 Code while connected to WireGuard. All three
resolve to Caddy at `10.66.66.1` through dnsmasq on VPN clients and through
`/etc/hosts` on the homelab itself. Keep the homelab and the selected T3
server online.

| Environment | HTTPS address | T3 listener |
| --- | --- | --- |
| Homelab | https://t3-homelab.jorik-dev.com | 10.66.66.1:3773 |
| PC | https://t3-pc.jorik-dev.com | 10.66.66.2:3773 |
| Laptop | https://t3-laptop.jorik-dev.com | 10.66.66.5:3773 |

Caddy terminates TLS and proxies HTTP and WebSocket upgrades to each T3
listener. The homelab listener uses its own WireGuard address. The other
two connections travel through the tunnel. Caddy checks the socket peer
with `remote_ip` so Cloudflare requests receive 403 regardless of forwarded
headers. The existing proxied Cloudflare wildcard covers all three names
for HTTP-01 renewal. Keep `10.66.66.1` in private DNS only.

On desktop, enabling Network access
under Settings → Sharing & access restarts the app and can bind to all
interfaces. Keep port 3773 restricted to WireGuard in the firewall.
For phone access, use Add environment with the host's HTTPS address and
a fresh pairing code from that host. For agent access, use Linked
environments on each computer or run `t3 environment link https://t3-pc.jorik-dev.com`
on the source to link the PC. Generate a fresh code on the destination
with `t3 pair`. Repeat for each direction you need. Links do not chain.

Verify discovery from a connected client. Each response should identify
the corresponding machine. If a name still resolves to Cloudflare and
returns 403, check the VPN DNS settings and clear stale DNS caches.

```bash
for name in t3-homelab t3-pc t3-laptop; do
  host -t A "$name.jorik-dev.com" 10.66.66.1
  curl -fsS "https://$name.jorik-dev.com/.well-known/t3/environment" | jq -r .label
done
```

## Before activation

Every Caddy hostname must have a **proxied** public DNS record in Cloudflare,
including private hostnames: Caddy renews their certificates with HTTP-01 through
Cloudflare. Keep TCP ports 80 and 443 forwarded to the homelab. Cloudflare must
forward `/.well-known/acme-challenge/*` without blocking, caching, or redirecting
it away from the challenge handler. Use Full (strict) TLS with a valid origin
certificate. TLS-ALPN validation is disabled because Cloudflare terminates TLS.
DNS-only hostnames need DNS-01 certificate validation before this restriction
can be activated. The WireGuard endpoint itself must remain DNS-only.

1. Make sure `10.66.66.0/24` does not overlap a network used by your clients.
2. Forward UDP port 51820 on your router to the homelab. Use a DNS name that
   resolves directly to your public IP as the client endpoint; an HTTP CDN or
   reverse proxy cannot carry this WireGuard UDP connection. If your connection
   is behind CGNAT, you need a reachable endpoint such as a VPS or an ISP public
   address before remote clients can connect.
3. Create a tunnel on each client using its WireGuard app, keeping its private
   key on that device. Add its **public** key to
   `nixos-installs/modules/wireguard-peers.nix`, using a unique `/32` address
   from `10.66.66.2` through `10.66.66.254`.
4. Keep your existing SSH session open and activate from it. The bootstrap
   configuration retains port 22 in the global `allowedTCPPorts` list, so you
   can still open new SSH connections over the LAN/public address while
   setting up the VPN. Private web services require the configured tunnel.
   An empty peer list is safe for this initial rebuild while port 22 is open;
   add your client public key and rebuild before testing the VPN.

```bash
sudo nixos-rebuild switch --flake path:/home/main/nix-config#nixos-homelab
sudo wg show wg0 public-key
```

The first activation generates `/var/lib/wireguard/private-key` with mode 0600.
The key persists across rebuilds. Back it up securely; it is never put in Git
or the Nix store. Use the public key printed above in the client configuration.

## Client configuration

Example for the device assigned `10.66.66.2`:

```ini
[Interface]
PrivateKey = CLIENT_PRIVATE_KEY
Address = 10.66.66.2/32
DNS = 10.66.66.1

[Peer]
PublicKey = SERVER_PUBLIC_KEY
Endpoint = YOUR_PUBLIC_IP_OR_DNS_NAME:51820
AllowedIPs = 10.66.66.0/24
PersistentKeepalive = 25
```

Import this locally on the client; do not commit a completed configuration with
its private key. Each client needs its own key and address. The client routes
only the VPN subnet through WireGuard. Its DNS queries go to the server's
resolver, which answers private hostnames with `10.66.66.1` and forwards other
queries upstream. Configure the client OS/browser to use this resolver rather
than a separate secure-DNS provider for these names. Public DNS records stay
proxied through Cloudflare for certificate renewal. Private AAAA queries receive
no public IPv6 address.

Keep using normal HTTPS names such as `https://s.jorik-dev.com` while connected.
Connecting directly to the origin's public address is blocked by the firewall,
even if the WireGuard tunnel is on. Through Cloudflare, private hosts return
HTTP 403. The private DNS answer directs the request through the tunnel.
Public Seerr, Jellyfin, Vaultwarden, Atuin, and Tutorials
names keep their public DNS answers and work without WireGuard.

## Close non-VPN SSH after setup

Keep the original SSH session open throughout these steps.

1. Connect the client to WireGuard. In a **new terminal on the client**, open a
   fresh SSH session directly to the server's VPN address:

   ```bash
   ssh main@10.66.66.1
   ```

2. From that VPN SSH session, edit `nixos-installs/modules/wireguard.nix`.
   Remove the bootstrap comment and change the global TCP list to:

   ```nix
   allowedTCPPorts = lib.mkForce [ ];
   ```

   Keep port 22 in `interfaces.wg0.allowedTCPPorts`.

3. Apply the change from the VPN SSH session:

   ```bash
   sudo nixos-rebuild switch --flake path:/home/main/nix-config#nixos-homelab
   ```

4. Open another **fresh** `ssh main@10.66.66.1` session to verify access after
   the rebuild. Existing sessions can survive firewall changes, so keeping a
   session connected does not by itself verify that new connections work.
   Confirm new SSH connections to the LAN/public address are now blocked.
   Once these checks pass, you can close the original SSH session.

If the initial VPN SSH connection fails, leave public port 22 in place and fix
the client configuration, peer public key, or UDP forwarding first. There is
no need to visit the server room for this sequence.

## Verify after activation

- On the server, `sudo wg show wg0` should show a recent client handshake.
- On a connected client, `nslookup s.jorik-dev.com 10.66.66.1` should return
  `10.66.66.1`; the normal HTTPS URL should load.
- From outside the VPN, private hostnames should return 403 through Cloudflare,
  while Seerr, Jellyfin, Atuin, Tutorials, and both Vaultwarden domains should
  work normally. Direct connections to the origin's public IPv4 and IPv6 on
  ports 80/443 should fail, including requests with forged forwarding headers.
- Check that public IPv4 and IPv6 cannot reach backend ports. After completing
  the SSH lockdown above, also verify that non-VPN SSH is blocked. Keep the
  torrent peer port 54345 reachable and remove obsolete router forwards and
  automatic UPnP mappings for private services.

See the [WireGuard quick start](https://www.wireguard.com/quickstart/),
[Caddy request matchers](https://caddyserver.com/docs/caddyfile/matchers#remote_ip),
and [Docker port publishing](https://docs.docker.com/engine/network/port-publishing/).
