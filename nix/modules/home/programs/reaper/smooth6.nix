{
  config,
  lib,
  pkgs,
  reaperFlake,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) implementProgram;
in
implementProgram {
  inherit config;
  name = "reaper";
  implementation = {
    programs = {
      reaper = {
        ini = {
          files = {
            "reaper-themeconfig.ini" = { };
          };
        };
        theme = {
          packages = [ reaperFlake.packages.${pkgs.stdenv.hostPlatform.system}.smooth6-theme ];
          active = "Smooth_6.ReaperThemeZip";
        };
      };
    };
  };
}
