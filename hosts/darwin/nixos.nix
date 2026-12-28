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
      settings = {
        # The disk password comes first at boot, so go straight to the lock screen
        # instead of a login. Logging out still ends up at the greeter.
        initial_session = {
          user = "hunter";
          command = "${pkgs.writeShellScript "locked-session" ''
            ${pkgs.coreutils}/bin/touch "$XDG_RUNTIME_DIR/quickshell-locked" || exit 1
            exec niri-session
          ''}";
        };
        default_session.command = "${pkgs.tuigreet}/bin/tuigreet --time --remember --cmd niri-session";
      };
    };
    power-profiles-daemon.enable = true;
    tailscale.enable = true;
  };

  programs.ssh.knownHosts."github.com".publicKey =
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl";

  fonts.packages = [ pkgs.nerd-fonts.jetbrains-mono ];
}
