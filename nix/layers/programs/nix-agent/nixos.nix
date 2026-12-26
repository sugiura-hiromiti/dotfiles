# nix-agent, the MCP server through which the agents manage the system, from
# the nix-agent input, with the rebuilds of the repository's flake that the
# primary account runs without a password.
{ nix-agent, ... }:
{
  layers.programs.nix-agent.nixos =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.dotfiles.programs.nix-agent;
    in
    {
      imports = [ nix-agent.nixosModules.default ];

      config = lib.mkIf cfg.active {
        programs.nix-agent = {
          enable = true;
          flake = config.dotfiles.base.paths.repository;
          package = nix-agent.packages.${pkgs.stdenv.hostPlatform.system}.default;
          privilegedAutomation = {
            enable = true;
            user = config.dotfiles.base.identity.account;
          };
        };
      };
    };
}
