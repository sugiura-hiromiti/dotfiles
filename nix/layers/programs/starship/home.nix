# Starship, the shell prompt, with its Nushell integration.
{
  layers.programs.starship.home =
    { config, lib, ... }:
    {
      config = lib.mkIf config.dotfiles.programs.starship.active {
        programs.starship = {
          enable = true;
          settings.battery.display = [
            { threshold = 20; }
          ];
          enableNushellIntegration = true;
        };
      };
    };
}
