# agent が system を管理するための MCP server の nix-agent。nix-agent の
# input から取る。primary account は、このリポジトリの flake の rebuild を、
# password なしで実行できる。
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
