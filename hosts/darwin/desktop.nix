# What a bare niri session lacks: Touch ID unlock, basic apps, fonts.
{ config, pkgs, ... }:
{
  # Aurora already offers Touch ID to sudo and polkit. In swaylock the password
  # goes first, so typing it never waits on the sensor: press Enter on an empty
  # prompt, then touch.
  security.pam.services.swaylock = {
    fprintAuth = true;
    rules.auth.fprintd.order = config.security.pam.services.swaylock.rules.auth.unix.order + 50;
  };

  # Same order for admin prompts: home/quickshell/AdminPrompt.qml relies on it.
  systemd.services."polkit-agent-helper@".serviceConfig.SuccessExitStatus = "SIGTERM";
  security.pam.services.polkit-1.rules.auth =
    let
      unix = config.security.pam.services.polkit-1.rules.auth.unix.order;
    in
    {
      # Tells the prompt that the password was refused.
      touchid-notice = {
        order = unix + 49;
        control = "optional";
        modulePath = "${pkgs.pam}/lib/security/pam_echo.so";
        args = [ "Trying Touch ID" ];
      };
      fprintd.order = unix + 50;
    };

  # Touch ID on its own, for the Quickshell lock screen (home/quickshell/Lock.qml).
  security.pam.services.quickshell-fingerprint.text = ''
    auth required ${config.services.fprintd.package}/lib/security/pam_fprintd.so max-tries=1 timeout=90
    account required ${pkgs.pam}/lib/security/pam_permit.so
  '';

  # The Touch ID sensor is the power button; niri makes a short press lock.
  services.logind.settings.Login.HandlePowerKey = "ignore";

  services = {
    gvfs.enable = true; # trash, network shares and phones in Nautilus
    udisks2.enable = true;
  };

  environment.systemPackages = with pkgs; [
    loupe
    mpv
    nautilus
    papers
  ];

  fonts.packages = with pkgs; [
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-color-emoji
  ];

  # System-wide, so ~/.config/mimeapps.list stays writable by apps.
  xdg.mime.defaultApplications = {
    "text/html" = "firefox.desktop";
    "x-scheme-handler/http" = "firefox.desktop";
    "x-scheme-handler/https" = "firefox.desktop";
    "inode/directory" = "org.gnome.Nautilus.desktop";
    "application/pdf" = "org.gnome.Papers.desktop";
    "image/png" = "org.gnome.Loupe.desktop";
    "image/jpeg" = "org.gnome.Loupe.desktop";
    "image/webp" = "org.gnome.Loupe.desktop";
    "image/gif" = "org.gnome.Loupe.desktop";
    "video/mp4" = "mpv.desktop";
    "video/webm" = "mpv.desktop";
    "video/x-matroska" = "mpv.desktop";
  };

  # Lets the battery panel switch the automatic keyboard light without a password.
  security.polkit.extraConfig = ''
    polkit.addRule(function(action, subject) {
      if (action.id == "org.freedesktop.systemd1.manage-units" &&
          action.lookup("unit") == "aurora-kbd-light.service" &&
          ["start", "stop"].indexOf(action.lookup("verb")) >= 0 &&
          subject.local && subject.active && subject.isInGroup("wheel")) {
        return polkit.Result.YES;
      }
    });

    // Lets the admin prompt give up on Touch ID when a password is typed.
    // Stopping a helper can only ever refuse a request.
    polkit.addRule(function(action, subject) {
      if (action.id == "org.freedesktop.systemd1.manage-units" &&
          /^polkit-agent-helper@[^/]*\.service$/.test(action.lookup("unit")) &&
          action.lookup("verb") == "stop" &&
          subject.local && subject.active && subject.isInGroup("wheel")) {
        return polkit.Result.YES;
      }
    });
  '';
}
