# direnv, with nix-direnv and the integration of Nushell.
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
