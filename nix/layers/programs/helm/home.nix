# Helm, the polyphonic synthesizer.
{
  layers.programs.helm.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      config = lib.mkIf config.dotfiles.programs.helm.active {
        home.packages = [ pkgs.helm ];
      };
    };
}
