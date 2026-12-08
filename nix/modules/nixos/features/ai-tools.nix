# The NixOS implementation of aiTools: nix-agent. The Home implementation
# installs the agents and their configuration.
{
  config,
  lib,
  ...
}:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) implementFeature;
in
implementFeature {
  inherit config;
  name = "aiTools";
  imports = [ ../../shared/features/ai-tools.nix ];

  implementation.dotfiles.programs.nix-agent.requestedBy.aiTools =
    "the agents manage NixOS through nix-agent";
}
