# ZBar, the reader of bar codes and QR codes.
{
  layers.programs.zbar.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      config = lib.mkIf config.dotfiles.programs.zbar.active {
        home.packages = [ pkgs.zbar ];
      };
    };
}
