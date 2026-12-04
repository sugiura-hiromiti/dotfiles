# The NixOS implementation of aiTools: nix-agent. The Home implementation
# installs the agents and their configuration.
{
  config,
  lib,
  ...
}:
let
  cfg = config.dotfiles.features.aiTools;
in
{
  imports = [ ../../shared/features/ai-tools.nix ];

  config = lib.mkIf cfg.active {
    dotfiles.programs.nix-agent.enable = lib.mkDefault true;
  };
}
