{
  layers.features.game.common =
    { lib, ... }:
    {
      options.dotfiles.features.game.prismlauncher.enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Prism Launcher を要求するかどうか。";
      };
    };
}
