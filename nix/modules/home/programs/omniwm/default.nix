{ config, lib, ... }:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
in
mkProgram {
  inherit config;
  name = "omniwm";
  description = "the repository-managed OmniWM configuration";
  implementation.xdg.configFile."omniwm/settings.toml".source = ./config/settings.toml;
}
