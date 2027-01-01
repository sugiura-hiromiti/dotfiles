{
  config,
  lib,
  pkgs,
  reaper-flake,
  ...
}:
let
  cfg = config.dotfiles.programs.reaper;
in
lib.mkIf (cfg.theme == "smooth6") {
  programs.reaper = {
    ini.files."reaper-themeconfig.ini" = { };
    theme = {
      packages = [ reaper-flake.packages.${pkgs.stdenv.hostPlatform.system}.smooth6-theme ];
      active = "Smooth_6.ReaperThemeZip";
    };
  };
}
