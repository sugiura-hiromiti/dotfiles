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
lib.mkIf (cfg.theme == "reaclassical") {
  programs.reaper.theme = {
    packages = [ reaper-flake.packages.${pkgs.stdenv.hostPlatform.system}.reaclassical-theme ];
    active = "ReaClassical WaveColors Light.ReaperThemeZip";
  };
}
