# 絵を描く app の Krita。nixpkgs から入れる。
{
  layers.programs.krita.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      config = lib.mkIf config.dotfiles.programs.krita.active {
        home.packages = [ pkgs.krita ];
      };
    };
}
