# コードの行数を数える tokei。
{
  layers.programs.tokei.home =
    {
      pkgs,
      ...
    }:
    {
      home.packages = [ pkgs.tokei ];
    };
}
