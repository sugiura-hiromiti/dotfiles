{
  layers.features.game.home =
    { config, lib, ... }:
    {
      config.dotfiles.features.game.requests.prismlauncher =
        lib.mkIf config.dotfiles.features.game.prismlauncher.enable "dotfiles.features.game.prismlauncher.enable selects it";
    };
}
