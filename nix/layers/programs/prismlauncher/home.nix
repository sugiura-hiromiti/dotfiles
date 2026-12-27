# Minecraft の launcher の Prism Launcher。
{
  layers.programs.prismlauncher.home =
    { config, lib, ... }:
    {
      programs.prismlauncher.enable = lib.mkDefault true;

      # launcher の data。instance と account が入っている。
      dotfiles.base.preservation.directories = [ "${config.dotfiles.base.paths.dataHome}/PrismLauncher" ];
    };
}
