{
  config,
  lib,
  ...
}:
let
  cfg = config.dotfiles.features.game;
in
{
  imports = [ ../../shared/features/game.nix ];

  config = lib.mkIf (cfg.active && cfg.prismlauncher.enable) {
    dotfiles.programs.prismlauncher.preserveData = lib.mkDefault true;
  };
}
