# agent が system を管理するための MCP server。primary account は、
# このリポジトリの flake の rebuild を、password なしで実行できる。
{
  config,
  identity,
  library,
  pkgs,
  nix-agent,
  ...
}:
{
  imports = [ nix-agent.nixosModules.default ];

  programs.nix-agent = {
    enable = true;
    flake = (library.directories.under config.users.users.${identity.account}.home).repository;
    package = nix-agent.packages.${pkgs.stdenv.hostPlatform.system}.default;
    privilegedAutomation = {
      enable = true;
      user = identity.account;
    };
  };
}
