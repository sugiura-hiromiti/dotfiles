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
      cfg = config.dotfiles.base.theme;
    in
    {
      imports = [ catppuccin.homeModules.catppuccin ];

      options.dotfiles.base.theme = {
        accent = lib.mkOption {
          type = lib.types.str;
          default = "blue";
          description = "Catppuccin の accent の色。";
        };

        cursorAccent = lib.mkOption {
          type = lib.types.str;
          default = "sky";
          description = "cursor の accent の色。";
        };

        autoEnable = lib.mkOption {
          type = lib.types.bool;
          default = pkgs.stdenv.hostPlatform.isLinux;
          defaultText = lib.literalExpression "pkgs.stdenv.hostPlatform.isLinux";
          description = "Catppuccin が対応する app の theme を、自動で有効にするかどうか。";
        };

        gtkIconAccent = lib.mkOption {
          type = lib.types.str;
          default = "sapphire";
          description = "GTK の icon の accent の色。";
        };

        yaziAccent = lib.mkOption {
          type = lib.types.str;
          default = "blue";
          description = "Yazi の accent の色。";
        };
      };

      config = {
        home = {
          pointerCursor = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
            name = lib.mkDefault "Alice Rolipop";
            enable = true;
            size = 45;
          };
        };
        catppuccin = {
          inherit (cfg) autoEnable flavor;
          enable = true;
          accent = lib.mkDefault cfg.accent;

          cursors = {
            enable = lib.mkDefault pkgs.stdenv.hostPlatform.isLinux;
            accent = lib.mkDefault cfg.cursorAccent;
          };

          gtk.icon.accent = lib.mkDefault cfg.gtkIconAccent;
          yazi.accent = lib.mkDefault cfg.yaziAccent;
          qutebrowser = {
            plainLook = true;
          };
        };
      };
    };
}
