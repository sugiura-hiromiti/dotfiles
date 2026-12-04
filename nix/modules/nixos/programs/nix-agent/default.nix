{
  accounts,
  config,
  lib,
  nixAgentPackage,
  ...
}:
let
  cfg = config.dotfiles.programs.nix-agent;
in
{
  options.dotfiles.programs.nix-agent.enable = lib.mkEnableOption "nix-agent";

  config = lib.mkIf cfg.enable {
    programs.nix-agent = {
      enable = true;
      flake = config.dotfiles.paths.repository;
      package = nixAgentPackage;
      privilegedAutomation = {
        enable = true;
        user = accounts.primary;
      };
    };
  };
}
