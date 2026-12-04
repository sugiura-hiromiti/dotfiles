{ lib, ... }:
{
  imports = import ../../lib/module-tree.nix { inherit lib; } [ ../shared ] ++ [
    ./programs/prismlauncher/default.nix
    ./features/dtm.nix
    ./features/game.nix
    ./features/session-gui.nix
    ./features/impermanence
    ./features/auto-rotation.nix
    ./features/osk.nix
  ];
}
