{ lib, homedir, pkgs, ... }:
{
  imports = [
    ./generic.nix
    ./generic-desktop.nix
    ./modules/zed-node-fix.nix
    ./modules/main-user.nix
    ./modules/reaper-extensions.nix
  ];

  xdg.configFile."autostart/t3code.desktop".source =
    "${pkgs.t3code}/share/applications/t3code.desktop";

  # T3 falls back to localhost for the whole session if it starts before networking.
  # The user manager cannot order its units against the system wg-quick service.
  xdg.configFile."systemd/user/app-t3code@autostart.service.d/wireguard.conf".text = ''
    [Service]
    TimeoutStartSec=infinity
    ExecStartPre=${pkgs.runtimeShell} -c 'until ${pkgs.iproute2}/bin/ip -4 -o address show dev homelab3 to 10.66.66.2/32 2>/dev/null | ${pkgs.gnugrep}/bin/grep -q .; do ${pkgs.coreutils}/bin/sleep 1; done'
  '';
}
