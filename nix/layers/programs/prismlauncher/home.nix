# Prism Launcher, the Minecraft launcher.
{
  layers.programs.prismlauncher.home =
    { config, lib, ... }:
    {
      config = lib.mkIf config.dotfiles.programs.prismlauncher.active {
        programs.prismlauncher.enable = lib.mkDefault true;

        # The data of the launcher: its instances and accounts.
        dotfiles.base.preservation.directories = [ "${config.dotfiles.base.paths.dataHome}/PrismLauncher" ];
      };
    };
}
