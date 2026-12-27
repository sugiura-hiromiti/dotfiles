# 減算方式の polyphonic synthesizer の synthv1。
{
  layers.programs.synthv1.home =
    {
      pkgs,
      ...
    }:
    {
      home.packages = [ pkgs.synthv1 ];
    };
}
