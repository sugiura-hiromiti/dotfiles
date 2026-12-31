# 上流の catppuccin の module は、ここで import する。kitty のように、
# app の theme をこれで決める Program も、その option を書く。
{ catppuccin, ... }:
{
  layers.base.theme.home =
    {
      config,
      lib,
      pkgs,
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
        autoEnable = isLinux;
        inherit (config.dotfiles.base.theme) flavor;
        accent = "blue";

        cursors = {
          enable = isLinux;
          accent = "sky";
        };

        gtk.icon.accent = "sapphire";
        yazi.accent = "blue";
        qutebrowser.plainLook = true;
      };
    };
}
