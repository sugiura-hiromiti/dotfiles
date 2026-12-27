# Feature の game。game のための app。Home の部分は、Prism Launcher を
# 要求する。
{
  layers.features.game.common =
    { lib, ... }:
    {
      options.dotfiles.features.game.prismlauncher.enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Whether to enable PrismLauncher with the game feature";
      };
    };
}
