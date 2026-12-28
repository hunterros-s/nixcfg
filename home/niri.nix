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
    ghostty
    playerctl
    swaybg
    wl-clipboard
    xwayland-satellite
  ];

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

  programs.waybar = {
    enable = true;
    systemd.enable = true;
    settings.main = {
      # The center stays empty: that is where the notch is.
      modules-left = [
        "niri/workspaces"
        "niri/window"
      ];
      modules-right = [
        "tray"
        "wireplumber"
        "network"
        "battery"
        "clock"
      ];
      "niri/window".max-length = 50;
      wireplumber = {
        format = "vol {volume}%";
        format-muted = "muted";
      };
      network = {
        format-wifi = "{essid}";
        format-ethernet = "wired";
        format-disconnected = "offline";
      };
      battery = {
        format = "bat {capacity}%";
        format-charging = "chg {capacity}%";
      };
      clock.format = "{:%a %b %d  %H:%M}";
    };
  };

  services = {
    mako.enable = true;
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
