# 往年の synthesizer の emulator の Bristol。
{
  layers.programs.bristol.home =
    {
      pkgs,
      ...
    }:
    {
      home.packages = [ pkgs.bristol ];
    };
}
