{
  layers.features.game.nixos =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.features.game;
    in
    {
      config = lib.mkIf (cfg.active && cfg.prismlauncher.enable) {
        dotfiles.base.preservation.userDirectories = [
          "${config.dotfiles.base.paths.dataHome}/PrismLauncher"
        ];
      };
    };
}
