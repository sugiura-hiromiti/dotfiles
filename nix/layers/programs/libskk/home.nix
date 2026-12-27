# このリポジトリにある、libskk の設定（`config/`）。input method の SKK 入力に
# 使う。
{
  layers.programs.libskk.home =
    {
      config,
      lib,
      ...
    }:
    {
      config = lib.mkIf config.dotfiles.programs.libskk.active {
        xdg.configFile."libskk" = {
          source = ./config;
          recursive = true;
        };
      };
    };
}
