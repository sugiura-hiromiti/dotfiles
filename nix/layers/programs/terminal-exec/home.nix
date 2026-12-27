# xdg-terminal-exec。提案中の Default Terminal Execution Specification の
# 実装。GIO は、Yazi のもののような、Terminal=true の desktop entry を、
# これを通して起動する。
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
