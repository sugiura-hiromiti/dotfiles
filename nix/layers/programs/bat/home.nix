# cat に、構文の highlight と Git との連携を加えた bat。
{
  layers.programs.bat.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      config = lib.mkIf config.dotfiles.programs.bat.active {
        home.packages = [ pkgs.bat ];
      };
    };
}
