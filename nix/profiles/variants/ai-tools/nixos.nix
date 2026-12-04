{
  accounts,
  config,
  nixAgentPackage,
  ...
}:
{
  programs.nix-agent = {
    enable = true;
    flake = config.dotfiles.paths.repository;
    package = nixAgentPackage;
    privilegedAutomation = {
      enable = true;
      user = accounts.primary;
    };
  };
}
