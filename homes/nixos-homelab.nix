{ lib, osConfig, pkgs, ... }:
let
  vpnAddress = lib.head (lib.splitString "/" (lib.head osConfig.networking.wireguard.interfaces.wg0.ips));
in
{
  imports = [
    ./generic.nix
    ./generic-server.nix
    ./modules/main-user.nix
  ];

  home.packages = [ pkgs.t3code ];

  systemd.user.services.t3code = {
    Unit.Description = "T3 Code headless server over WireGuard";
    Service = {
      ExecStart = "${pkgs.t3code}/bin/t3 serve --host ${vpnAddress} --port 3773";
      # The user manager can start before wg0 has its address.
      Restart = "on-failure";
      RestartSec = 10;
      # t3 serve prints a one-time pairing link on stdout.
      StandardOutput = "null";
      StandardError = "journal";
    };
    Install.WantedBy = [ "default.target" ];
  };
}
