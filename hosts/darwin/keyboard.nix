# Cmd+letter reaches apps as the Ctrl shortcut they expect. Every other Cmd
# combination stays Super+key for niri, which has these letters on Option.
# Emergency exit if a remap goes wrong: hold Backspace+Escape+Enter.
{
  services.keyd = {
    enable = true;
    keyboards.default.settings.meta = {
      a = "C-a";
      f = "C-f";
      t = "C-t";
      w = "C-w";
      x = "C-x";
      z = "C-z";
      # Not Ctrl+C/V: Ctrl+C would kill whatever is running in a terminal.
      c = "C-insert";
      v = "S-insert";
    };
  };

  # Typing now comes from keyd's virtual keyboard; without this, libinput stops
  # ignoring the trackpad while you type.
  environment.etc."libinput/local-overrides.quirks".text = ''
    [keyd virtual keyboard]
    MatchUdevType=keyboard
    MatchName=keyd virtual keyboard
    AttrKeyboardIntegration=internal
  '';
}
