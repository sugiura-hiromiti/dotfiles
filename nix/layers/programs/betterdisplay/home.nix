# macOS の display を管理する BetterDisplay。
{
  layers.programs.betterdisplay.home =
    {
      pkgs,
      ...
    }:
    {
      home.packages = [ pkgs.betterdisplay ];
    };
}
