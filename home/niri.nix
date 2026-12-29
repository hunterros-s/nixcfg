{ pkgs, ... }:
let
  # Fail the rebuild on a bad config instead of at login.
  niriConfig = pkgs.runCommand "niri-config.kdl" { } ''
    ${pkgs.niri}/bin/niri validate -c ${./niri.kdl}
    cp ${./niri.kdl} $out
  '';
  # Returns once the screen is really locked, which sleep has to wait for.
  # swaylock is only the fallback for when the shell is not running.
  lockScreen = pkgs.writeShellApplication {
    name = "lock-screen";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.quickshell
      pkgs.swaylock
    ];
    text = ''
      ipc() { timeout 2 qs -c default ipc call lock "$1"; }
      if ipc lock; then
        for _ in {1..20}; do
          [ "$(ipc secure)" = true ] && exit 0
          sleep 0.1
        done
      fi
      exec swaylock -f
    '';
  };

  # The first session after boot starts without a login, but locked: greetd leaves
  # the marker (hosts/darwin/nixos.nix) and the shell locks when it sees it.
  # This makes sure something did.
  lockAtLogin = pkgs.writeShellApplication {
    name = "lock-at-login";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.quickshell
      pkgs.swaylock
    ];
    text = ''
      # PAM starts the keyring but leaves it uninitialised, and then unlocking the
      # screen could not open it.
      timeout 3 /run/wrappers/bin/gnome-keyring-daemon --start --components=secrets >/dev/null || true

      [ -e "$XDG_RUNTIME_DIR/quickshell-locked" ] || exit 0
      while [ "$SECONDS" -lt 8 ]; do
        if [ "$(timeout 1 qs -c default ipc call lock secure 2>/dev/null)" = true ]; then
          exit 0
        fi
        # Unlocked already.
        [ -e "$XDG_RUNTIME_DIR/quickshell-locked" ] || exit 0
        sleep 0.2
      done
      exec swaylock -f
    '';
  };

  # A locked Mac nobody is using does not need its screen on.
  screenOffIfLocked = pkgs.writeShellScript "screen-off-if-locked" ''
    if [ -e "$XDG_RUNTIME_DIR/quickshell-locked" ]; then
      ${pkgs.niri}/bin/niri msg action power-off-monitors
    fi
  '';
in
{
  home.packages = with pkgs; [
    lockAtLogin
    lockScreen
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

  # For WebGPU, which Firefox only runs in software here. All three features are
  # needed: without the ANGLE ones, WebGPU canvases stay blank. The unsafe flag
  # skips GPU safety checks, so Firefox stays the default browser.
  programs.chromium = {
    enable = true;
    commandLineArgs = [
      "--ozone-platform=wayland"
      "--enable-unsafe-webgpu"
      "--enable-features=Vulkan,VulkanFromANGLE,DefaultANGLEVulkan"
    ];
  };

  programs.ghostty = {
    enable = true;
    # Cmd+C and Cmd+V arrive as these; see hosts/darwin/keyboard.nix.
    settings = {
      # niri blurs what shows through (niri.kdl).
      background-opacity = 0.85;
      keybind = [
        "ctrl+insert=copy_to_clipboard"
        "shift+insert=paste_from_clipboard"
      ];
    };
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

  programs.fuzzel = {
    enable = true;
    # The default background, slightly see-through for the blur.
    settings.colors.background = "fdf6e3eb";
  };
  programs.swaylock = {
    enable = true;
    settings.color = "1a1a1a";
  };

  services = {
    swayidle = {
      enable = true;
      events = {
        before-sleep = "${lockScreen}/bin/lock-screen";
        lock = "${lockScreen}/bin/lock-screen";
      };
      timeouts = [
        {
          timeout = 60;
          command = "${screenOffIfLocked}";
        }
        {
          timeout = 600;
          command = "${lockScreen}/bin/lock-screen";
        }
        {
          timeout = 660;
          command = "${pkgs.niri}/bin/niri msg action power-off-monitors";
        }
      ];
    };
  };
}
