# direnv と、nix-direnv と、Nushell との連携。
{
  layers.programs.direnv.home = {
    programs.direnv = {
      enable = true;
      nix-direnv.enable = true;
      enableNushellIntegration = true;
    };
  };
}
