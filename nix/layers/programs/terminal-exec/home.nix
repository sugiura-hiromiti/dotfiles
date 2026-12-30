# xdg-terminal-exec。GIO は、Yazi のもののような、Terminal=true の
# desktop entry を、これを通して起動する。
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
        description = "使う terminal の desktop file ID（優先する順）。空なら、xdg-terminal-exec が自分で探す。";
      };

      config = {
        xdg.terminal-exec = {
          enable = true;
          settings = lib.mkIf (cfg.desktopIds != [ ]) { default = cfg.desktopIds; };
        };
      };
    };
}
