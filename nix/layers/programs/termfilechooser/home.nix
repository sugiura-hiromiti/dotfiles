# terminal の中の Yazi で file を選ばせる xdg-desktop-portal-termfilechooser。
# `values.nix` の wrapper を通して動かす。選ばれていなくても、
# portal の Provider として登録する。
{ config, ... }:
let
  inherit (config.layers.programs.termfilechooser.values) wrapper;
in
{
  layers.programs.termfilechooser.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.dotfiles.programs.termfilechooser;
      termfilechooserWrapper = wrapper pkgs {
        inherit (cfg) package terminal;
        fileManager = cfg.fileManager.package;
      };
    in
    {
      options.dotfiles.programs.termfilechooser = {
        package = lib.mkOption {
          type = lib.types.package;
          default = pkgs.xdg-desktop-portal-termfilechooser;
          defaultText = lib.literalExpression "pkgs.xdg-desktop-portal-termfilechooser";
          description = "xdg-desktop-portal-termfilechooser package.";
        };
        fileManager.package = lib.mkOption {
          type = lib.types.package;
          description = "Yazi-compatible package providing bin/yazi with --chooser-file and --cwd-file support.";
        };
        terminal = {
          package = lib.mkOption {
            type = lib.types.package;
            description = "Package of the Terminal, which is added to the wrapper's PATH.";
          };
          command = lib.mkOption {
            type = lib.types.str;
            description = ''
              Shell-escaped command that runs the argv appended to it in the
              Terminal, and exits after it.
            '';
          };
        };
      };

      config = lib.mkMerge [
        # 選ばれていなくても登録する。package を読むのは、選ばれたときだけ。
        { dotfiles.base.providers.portal.termfilechooser.package = cfg.package; }
        (lib.mkIf cfg.active {
          xdg.configFile."xdg-desktop-portal-termfilechooser/config".text = ''
            [filechooser]
            cmd=${lib.getExe termfilechooserWrapper}
            default_dir=$HOME
            open_mode=suggested
            save_mode=suggested
          '';
        })
      ];
    };
}
