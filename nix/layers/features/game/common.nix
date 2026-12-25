# The Feature game: game related tools. Its Home requests Prism Launcher, and
# its NixOS keeps the data of the launcher.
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
