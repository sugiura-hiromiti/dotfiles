# zoxide, the directory jumper, with its Nushell integration.
{
  layers.programs.zoxide.home =
    { config, lib, ... }:
    {
      config = lib.mkIf config.dotfiles.programs.zoxide.active {
        programs.zoxide = {
          enable = true;
          enableNushellIntegration = true;
        };
      };
    };
}
