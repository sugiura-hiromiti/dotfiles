# xdg-terminal-exec, the proposed Default Terminal Execution Specification.
# GIO starts desktop entries with Terminal=true, such as Yazi's, through it.
{
  layers.programs.terminal-exec.home =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.programs.terminal-exec;
    in
    {
      options.dotfiles.programs.terminal-exec.desktopIds = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = ''
          Desktop file IDs of the Terminals that xdg-terminal-exec tries, in order
          of decreasing priority. Without one, it falls back to its own search.
        '';
      };

      config = lib.mkIf cfg.active {
        xdg.terminal-exec = {
          enable = true;
          settings = lib.mkIf (cfg.desktopIds != [ ]) { default = cfg.desktopIds; };
        };
      };
    };
}
