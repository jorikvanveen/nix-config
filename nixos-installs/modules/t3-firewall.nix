{ config, lib, ... }:
let
  # Match the homelab subnet regardless of the WireGuard interface name.
  homelabInterfaces = lib.filterAttrs (
    _: interface:
    interface.type == "wireguard"
    && lib.any (lib.hasPrefix "10.66.66.") (interface.address or interface.ips)
  ) (config.networking.wg-quick.interfaces // config.networking.wireguard.interfaces);
in
{
  networking.firewall.interfaces = lib.mapAttrs (_: _: {
    allowedTCPPorts = [ 3773 ]; # T3 Code
  }) homelabInterfaces;
}
