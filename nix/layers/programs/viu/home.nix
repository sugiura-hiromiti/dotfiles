# terminal に画像を表示する viu。
{
  layers.programs.viu.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      config = lib.mkIf config.dotfiles.programs.viu.active {
        home.packages = [ pkgs.viu ];
      };
    };
}
