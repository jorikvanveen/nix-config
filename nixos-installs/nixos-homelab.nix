{ pkgs, lib, ... }: {
  imports = [
    # Include the results of the hardware scan.
    ./hardware/nixos-homelab-hardware.nix

    ./generic-cli.nix

    ./modules/main-user.nix
    ./modules/media-storage.nix
    ./modules/syncthing-homelab.nix
    ./modules/systemd-boot.nix
    ./modules/sops.nix
    ./modules/docker.nix
    ./modules/wireguard.nix
    ./modules/ignore-lid-switch.nix
    ./modules/nvidia.nix
    ./modules/platen.nix


    ./modules/services/atuin.nix
    ./modules/services/jellyfin.nix
    ./modules/services/radarr.nix
    ./modules/services/sonarr.nix
    ./modules/services/jackett.nix
    ./modules/services/prowlarr.nix
    ./modules/services/autobrr.nix
    ./modules/services/sabnzbd.nix
    ./modules/services/open-webui.nix
    ./modules/services/caddy.nix
    #./modules/services/nextcloud.nix
    ./modules/services/rust-motd.nix
    ./modules/services/ssh.nix
    ./modules/services/minecraft.nix
    ./modules/services/plausible.nix
    #./modules/services/rdt-client.nix
    ./modules/services/qbittorrent.nix
    ./modules/services/earlyoom.nix
    #./modules/services/zilean.nix
    #./modules/services/zurg.nix
    #./modules/services/navidrome.nix
    #./modules/services/gonic.nix
    ./modules/services/spottarr.nix
    ./modules/services/lidarr.nix
    #./modules/services/riven.nix
    ./modules/services/vaultwarden.nix
    #./modules/services/hoarder.nix
    ./modules/services/audiobookshelf.nix
    ./modules/services/radicale.nix
    ./modules/services/calibre-web.nix
    ./modules/services/ebookdl-web.nix
    ./modules/services/hovyu-backend.nix
    #./modules/services/gitlab-runner.nix
    ./modules/services/ci-webhook.nix
    ./modules/services/actual.nix
    #./modules/services/cross-seed.nix
    ./modules/services/qui.nix
    ./modules/services/hermes.nix

    ./modules/sync-backup.nix
    ./modules/claude-timer.nix
    ./modules/pc-as-substituter.nix
    ./modules/services/hermes.nix
    ./modules/services/matrix-conduit.nix
    ./modules/services/ntfy.sh
    ./modules/services/seerr.nix
  ];

  environment.systemPackages = [
    pkgs.neovim
    pkgs.git

    pkgs.jellyfin
    pkgs.jellyfin-ffmpeg
    pkgs.jellyfin-web
  ];

  # Disable printing
  services.printing.enable = lib.mkForce false;

  networking.hostName = "nixos-homelab";
  networking.firewall.enable = true;

  # The normal firewall trusts incusbr0 before checking per-interface ports.
  # Only wg0 may reach T3 remotely. Local t3 pair uses the host's loopback route.
  networking.nftables.tables.t3code = {
    family = "inet";
    content = ''
      chain input {
        type filter hook input priority filter - 1; policy accept;
        iifname != { "wg0", "lo" } ip daddr 10.66.66.1 tcp dport 3773 drop
      }
    '';
  };

  system.stateVersion = "24.05";
}
