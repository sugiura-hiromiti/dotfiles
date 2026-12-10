{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
  signals = import ./signals.nix { inherit pkgs; };
in
mkProgram {
  inherit config;
  name = "wvkbd";
  description = "wvkbd on-screen keyboard";

  options.toggleCommand = lib.mkOption {
    type = lib.types.str;
    readOnly = true;
    default = signals.toggle;
    description = "Command to toggle wvkbd visibility.";
  };

  implementation = {
    home.packages = [ pkgs.wvkbd ];
    systemd.user.services.wvkbd = {
      Unit = {
        Description = "Wayland virtual keyboard";
        PartOf = [ "graphical-session.target" ];
        After = [ "graphical-session.target" ];
      };
      Service = {
        ExecStart = "${pkgs.wvkbd}/bin/wvkbd-mobintl --hidden --non-exclusive --dock right --ratio 0.5";
        Restart = "on-failure";
      };
      Install.WantedBy = [ "graphical-session.target" ];
    };
  };
}
