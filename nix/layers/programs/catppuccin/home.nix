# 上流の module は、ここで import する。app ごとの設定は、その app の Program が
# 書く。
{
  lib,
  pkgs,
  catppuccin,
  identity,
  layers,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) isLinux;
in
{
  imports = [ catppuccin.homeModules.catppuccin ];

  home.pointerCursor = lib.mkIf isLinux {
    enable = true;
    size = 45;
  };
  catppuccin = {
    enable = true;
    flavor = layers.programs.catppuccin.values.flavorOf identity;
    autoEnable = isLinux;
    accent = "blue";
    cursors = {
      enable = isLinux;
      accent = "sky";
    };
    gtk.icon.accent = "sapphire";
  };
}
