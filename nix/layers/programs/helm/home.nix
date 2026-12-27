# polyphonic synthesizer の Helm。
{
  layers.programs.helm.home =
    {
      pkgs,
      ...
    }:
    {
      home.packages = [ pkgs.helm ];
    };
}
