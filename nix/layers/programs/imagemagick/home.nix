# command line で画像を編集し、変換する ImageMagick。
{
  layers.programs.imagemagick.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      config = lib.mkIf config.dotfiles.programs.imagemagick.active {
        home.packages = [ pkgs.imagemagick ];
      };
    };
}
