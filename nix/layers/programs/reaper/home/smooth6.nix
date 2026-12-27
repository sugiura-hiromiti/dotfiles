# REAPER の theme の Smooth 6。reaper-flake の input から取る。
# entry の `theme` が "smooth6"（既定）のときに使う。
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
