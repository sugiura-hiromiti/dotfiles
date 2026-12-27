# 往年の synthesizer の emulator の Bristol。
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
