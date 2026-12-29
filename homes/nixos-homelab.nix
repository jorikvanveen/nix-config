{ pkgs, ... }:
let
  vpnAddress = "10.66.66.1";
  t3code = pkgs.t3code.override {
    enableCodex = true;
    enableOpencode = true;
  };
  # The user manager starts independently of the system's WireGuard unit.
  # Fail the pre-check and let Restart retry until wg0 owns this exact IP.
  checkWireGuard = pkgs.writeShellScript "t3code-check-wg0" ''
    ${pkgs.iproute2}/bin/ip -4 -o address show dev wg0 to ${vpnAddress}/32 |
      ${pkgs.gnugrep}/bin/grep -q .
  '';
in
{
  imports = [
    ./generic.nix
    ./generic-server.nix
    ./modules/main-user.nix
  ];

  home.packages = [ t3code ];

  systemd.user.services.t3code = {
    Unit.Description = "T3 Code headless server over WireGuard";
    Service = {
      ExecStartPre = "${checkWireGuard}";
      ExecStart = "${t3code}/bin/t3 serve --host ${vpnAddress} --port 3773";
      Restart = "on-failure";
      RestartSec = 10;
      # Keep startup credentials out of the journal. Pair interactively with t3 pair.
      StandardOutput = "null";
      StandardError = "null";
    };
    Install.WantedBy = [ "default.target" ];
  };
}
