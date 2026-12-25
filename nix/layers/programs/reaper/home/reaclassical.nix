# The ReaClassical theme of REAPER, from the reaper-flake input, while the
# entry's `theme` is "reaclassical".
{ reaper-flake, ... }:
{
  layers.programs.reaper.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.dotfiles.programs.reaper;
    in
    {
      config = lib.mkIf (cfg.active && cfg.theme == "reaclassical") {
        programs = {
          reaper = {
            theme = {
              packages = [ reaper-flake.packages.${pkgs.stdenv.hostPlatform.system}.reaclassical-theme ];
              active = "ReaClassical WaveColors Light.ReaperThemeZip";
            };
          };
        };
      };
    };
}
