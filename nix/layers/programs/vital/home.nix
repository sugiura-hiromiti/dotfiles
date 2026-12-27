# wavetable synthesizer の Vital。
{
  layers.programs.vital.home =
    {
      pkgs,
      ...
    }:
    {
      home.packages = [ pkgs.vital ];
    };
}
