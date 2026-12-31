# Minecraft の launcher の Prism Launcher。
{
  layers.programs.prismlauncher.home =
    { config, ... }:
    {
      programs.prismlauncher.enable = true;

      # instance と account が入っている。
      dotfiles.base.preservation.directories = [ "${config.dotfiles.base.paths.dataHome}/PrismLauncher" ];
    };
}
