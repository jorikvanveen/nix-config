
# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ pkgs, inputs, homedir, ... }:
{
  imports =
    [
      ./hardware/nixos-pc-hardware.nix

      ./generic-cli.nix
      ./generic-desktop.nix

      ./modules/main-user.nix
      ./modules/network.nix
      ./modules/syncthing-pc.nix
      ./modules/sshfs.nix
      ./modules/sops.nix
      ./modules/services/sunshine.nix
      ./modules/auto-login.nix
      ./modules/ddcutil.nix
      ./modules/services/ssh.nix
      ./modules/reaper.nix
      ./modules/vinegar.nix
      ./modules/input-remapper.nix
      #./modules/xmrig.nix
      ./modules/wivrn.nix
      ./modules/docker.nix
      #./modules/cachy-kernel.nix
      ./modules/kde-specialisation.nix
      ./modules/shared-keyring.nix
      ./modules/mesa-git.nix
      ./modules/ulimit-fix.nix
      ./modules/ryubing.nix
      ./modules/moza-udev.nix
      ./modules/services/hermes.nix
    ];

  boot.kernel.sysctl."fs.file-max" = 99999999;

  networking.hostName = "nixos-pc"; # Define your hostname.
  networking.firewall.enable = true;
  networking.firewall.interfaces."homelab3".allowedTCPPorts = [ 3773 ]; # T3 Code
  #networking.interfaces.enp34s0.wakeOnLan.enable = true;

  networking.wg-quick.interfaces.homelab3 = {
    autostart = true;
    privateKeyFile = "${homedir}/.config/wireguard/wg.key";
    address = [ "10.66.66.2/32" ];
    dns = [ "10.66.66.1" ];
    peers = [
      {
        publicKey = "kI1r0BbsCCsDFiGF4YVlT2mmh+DJ0Jy9AA/kOR6hJE0=";
        endpoint = "77.163.185.179:51820";
        allowedIPs = [ "10.66.66.0/24" ];
        persistentKeepalive = 25;
      }
    ];
  };

  musnix.enable = false;

  environment.systemPackages = [
    inputs.zen_flake.packages.x86_64-linux.default

    pkgs.goverlay
    pkgs.vkbasalt
    pkgs.protontricks
    pkgs.protonplus
    pkgs.openrgb-with-all-plugins
    pkgs.mesa-demos
  ];

  nix.settings = {
    extra-substituters = [
      "https://zed.cachix.org"
    ];
    extra-trusted-public-keys = [
      "zed.cachix.org-1:/pHQ6dpMsAZk2DiP4WCL0p9YDNKWj2Q5FL20bNmw1cU="
    ];
  };

  # Use compressed RAM before either swap area on the busy system SSD.
  zramSwap = {
    enable = true;
    algorithm = "lz4";
    memoryPercent = 50;
    priority = 100;
  };

  swapDevices = [
    {
      device = "/swapfile";
      size = 32 * 1024;
      priority = -2;
    }
  ];

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "24.11"; # Did you read the comment?
}
