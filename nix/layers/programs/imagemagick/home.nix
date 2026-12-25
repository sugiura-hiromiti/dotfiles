# ImageMagick, the editor and converter of images on the command line.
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
