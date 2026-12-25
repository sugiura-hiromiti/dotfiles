# The Smooth 6 theme of REAPER, from the reaper-flake input, while the entry's
# `theme` is "smooth6", the default.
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
      config = lib.mkIf (cfg.active && cfg.theme == "smooth6") {
        programs = {
          reaper = {
            ini = {
              files = {
                "reaper-themeconfig.ini" = { };
              };
            };
            theme = {
              packages = [ reaper-flake.packages.${pkgs.stdenv.hostPlatform.system}.smooth6-theme ];
              active = "Smooth_6.ReaperThemeZip";
            };
          };
        };
      };
    };
}
