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
        theme = {
          packages = [ reaperFlake.packages.${pkgs.stdenv.hostPlatform.system}.reaclassical-theme ];
          active = "ReaClassical WaveColors Light.ReaperThemeZip";
        };
      };
    };
  };
}
