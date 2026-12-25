# wvkbd, the on-screen keyboard, as a service of the graphical session. The
# commands that signal the service are in `values.nix`.
{ config, ... }:
let
  inherit (config.layers.programs.wvkbd.values) signals;
in
{
  layers.programs.wvkbd.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      options.dotfiles.programs.wvkbd.toggleCommand = lib.mkOption {
        type = lib.types.str;
        readOnly = true;
        default = (signals pkgs).toggle;
        description = "Command to toggle wvkbd visibility.";
      };

      config = lib.mkIf config.dotfiles.programs.wvkbd.active {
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
    };
}
