{
  accounts,
  config,
  lib,
  nixAgentPackage,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
in
mkProgram {
  inherit config;
  name = "nix-agent";
  description = "nix-agent";
  implementation.programs.nix-agent = {
    enable = true;
    flake = config.dotfiles.base.paths.repository;
    package = nixAgentPackage;
    privilegedAutomation = {
      enable = true;
      user = accounts.primary;
    };
  };
}
