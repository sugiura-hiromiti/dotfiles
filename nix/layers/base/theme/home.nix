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
        name = lib.mkDefault "Alice Rolipop";
        enable = true;
        size = 45;
      };
      catppuccin = {
        enable = true;
        autoEnable = isLinux;
        inherit (config.dotfiles.base.theme) flavor;
        accent = lib.mkDefault "blue";

        cursors = {
          enable = lib.mkDefault isLinux;
          accent = lib.mkDefault "sky";
        };

        gtk.icon.accent = lib.mkDefault "sapphire";
        yazi.accent = lib.mkDefault "blue";
        qutebrowser.plainLook = true;
      };
    };
}
