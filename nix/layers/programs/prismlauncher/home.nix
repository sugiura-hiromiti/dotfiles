# Prism Launcher, the Minecraft launcher.
{
  layers.programs.prismlauncher.home =
    { config, lib, ... }:
    {
      config = lib.mkIf config.dotfiles.programs.prismlauncher.active {
        programs.prismlauncher.enable = lib.mkDefault true;
      };
    };
}
