{ pkgs, ... }:
{
  imports = [
    ../common.nix
    # Copied from /etc/nixos/machine.nix on the Mac; holds its filesystem UUIDs.
    ./machine.nix
    ./desktop.nix
    ./keyboard.nix
  ];

  aurora.update.flake = "/home/hunter/nixcfg#darwin";

  # /boot is only 1 GB and holds a kernel and initrd per generation.
  boot.loader.grub.configurationLimit = 8;

  networking.hostName = "darwin";

  users.users.hunter.extraGroups = [ "networkmanager" ];

  # Aurora only turns this on for its KDE and GNOME profiles.
  zramSwap.enable = true;

  programs.niri.enable = true;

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
  };

  fonts.packages = [ pkgs.nerd-fonts.jetbrains-mono ];
}
