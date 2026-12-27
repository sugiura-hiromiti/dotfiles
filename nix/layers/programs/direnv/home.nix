# direnv と、nix-direnv と、Nushell との連携。
{
  layers.programs.direnv.home =
    { config, lib, ... }:
    {
      config = lib.mkIf config.dotfiles.programs.direnv.active {
        programs.direnv = {
          enable = true;
          nix-direnv.enable = true;
          enableNushellIntegration = true;
        };
      };
    };
}
