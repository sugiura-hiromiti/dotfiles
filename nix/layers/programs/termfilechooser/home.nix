# terminal の中の Yazi で file を選ばせる xdg-desktop-portal-termfilechooser。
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
      package = pkgs.xdg-desktop-portal-termfilechooser;
      termfilechooserWrapper = wrapper pkgs {
        inherit package;
        inherit (cfg) terminal;
        fileManager = cfg.fileManager.package;
      };
    in
    {
      options.dotfiles.programs.termfilechooser = {
        fileManager.package = lib.mkOption {
          type = lib.types.package;
          description = "`bin/yazi` を持つ package。`--chooser-file` と `--cwd-file` を受け付けるもの。";
        };
        terminal = {
          package = lib.mkOption {
            type = lib.types.package;
            description = "terminal の package。wrapper の `PATH` に入る。";
          };
          command = lib.mkOption {
            type = lib.types.str;
            description = "後ろに足された argv を terminal の中で実行し、それが終わると終わる command。shell 用に escape したもの。";
          };
        };
      };

      config = {
        dotfiles.base.providers.portal.termfilechooser = { inherit package; };

        xdg.configFile."xdg-desktop-portal-termfilechooser/config".text = ''
          [filechooser]
          cmd=${lib.getExe termfilechooserWrapper}
          default_dir=$HOME
          open_mode=suggested
          save_mode=suggested
        '';
      };
    };
}
