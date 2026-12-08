{
  config,
  lib,
  ...
}:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) implementFeature;
  cfg = config.dotfiles.features.game;
in
implementFeature {
  inherit config;
  name = "game";
  imports = [ ../../shared/features/game.nix ];

  implementation = lib.mkIf cfg.prismlauncher.enable {
    dotfiles.programs.prismlauncher.requestedBy.game =
      "dotfiles.features.game.prismlauncher.enable selects it";
  };
}
