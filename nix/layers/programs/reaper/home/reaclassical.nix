# REAPER の theme の ReaClassical。reaper-flake の input から取る。
# entry の `theme` が "reaclassical" のときに使う。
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
