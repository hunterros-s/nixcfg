{ pkgs, ... }:
let
  user = import ../../users/hunter.nix;
in
{
  imports = [
    # Copied from /etc/nixos/machine.nix on the Mac; holds its filesystem UUIDs.
    ./machine.nix
    ./desktop.nix
    ./keyboard.nix
  ];

  aurora.update.flake = "/home/hunter/nixcfg#darwin";

  # /boot is only 1 GB and holds a kernel and initrd per generation.
  boot.loader.grub.configurationLimit = 8;

  networking.hostName = "darwin";

  time.timeZone = "America/New_York";
  i18n.defaultLocale = "en_US.UTF-8";

  users.users.hunter = {
    isNormalUser = true;
    description = user.fullName;
    extraGroups = [
      "wheel"
      "networkmanager"
    ];
    shell = pkgs.zsh;
    openssh.authorizedKeys.keys = user.sshKeys;
  };

  nix = {
    settings = {
      auto-optimise-store = true;
      flake-registry = "";
      extra-substituters = [ "https://cache.numtide.com" ];
      extra-trusted-public-keys = [
        "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
      ];
    };

    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 14d";
    };
  };

  # Aurora only turns this on for its KDE and GNOME profiles.
  zramSwap.enable = true;

  programs = {
    niri.enable = true;
    nix-ld.enable = true;
    zsh.enable = true;
  };

  services = {
    greetd = {
      enable = true;
      useTextGreeter = true;
      settings.default_session.command = "${pkgs.tuigreet}/bin/tuigreet --time --remember --cmd niri-session";
    };
    power-profiles-daemon.enable = true;
    tailscale.enable = true;
  };

  fonts.packages = [ pkgs.nerd-fonts.jetbrains-mono ];
}
