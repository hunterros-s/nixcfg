{ pkgs, ... }:
let
  # Fail the rebuild on a bad config instead of at login.
  niriConfig = pkgs.runCommand "niri-config.kdl" { } ''
    ${pkgs.niri}/bin/niri validate -c ${./niri.kdl}
    cp ${./niri.kdl} $out
  '';
in
{
  home.packages = with pkgs; [
    brightnessctl
    firefox
    overskride
    pwvucontrol
    playerctl
    swaybg
    wl-clipboard
    xwayland-satellite
  ];

  programs.quickshell = {
    enable = true;
    configs.default = ./quickshell;
    activeConfig = "default";
    systemd.enable = true;
  };
  # Restart the bar when its files change; the unit itself stays the same.
  systemd.user.services.quickshell.Unit.X-Restart-Triggers = [ "${./quickshell}" ];

  programs.ghostty = {
    enable = true;
    # Cmd+C and Cmd+V arrive as these; see hosts/darwin/keyboard.nix.
    settings.keybind = [
      "ctrl+insert=copy_to_clipboard"
      "shift+insert=paste_from_clipboard"
    ];
  };

  dconf.settings."org/gnome/desktop/interface".color-scheme = "prefer-dark";

  xdg.configFile."niri/config.kdl".source = niriConfig;

  home.pointerCursor = {
    enable = true;
    gtk.enable = true;
    x11.enable = true;
    package = pkgs.adwaita-icon-theme;
    name = "Adwaita";
    size = 24;
  };

  fonts.fontconfig.enable = true;

  programs.fuzzel.enable = true;
  programs.swaylock = {
    enable = true;
    settings.color = "1a1a1a";
  };

  services = {
    polkit-gnome.enable = true;
    swayidle = {
      enable = true;
      events.before-sleep = "${pkgs.swaylock}/bin/swaylock -f";
      timeouts = [
        {
          timeout = 600;
          command = "${pkgs.swaylock}/bin/swaylock -f";
        }
      ];
    };
  };
}
