# Bristol, the emulator of vintage synthesizers.
{
  layers.programs.bristol.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      config = lib.mkIf config.dotfiles.programs.bristol.active {
        home.packages = [ pkgs.bristol ];
      };
    };
}
