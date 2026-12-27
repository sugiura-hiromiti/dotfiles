# どの Home の構成にも共通の、Catppuccin と pointer の cursor。flavor は、
# この単位の `common`（`dotfiles.base.theme.flavor`）で決まる。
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
          description = "Catppuccin accent for Home Manager integrations.";
        };

        cursorAccent = lib.mkOption {
          type = lib.types.str;
          default = "sky";
          description = "Catppuccin cursor accent.";
        };

        autoEnable = lib.mkOption {
          type = lib.types.bool;
          default = pkgs.stdenv.hostPlatform.isLinux;
          defaultText = lib.literalExpression "pkgs.stdenv.hostPlatform.isLinux";
          description = "Whether to automatically enable supported Catppuccin integrations.";
        };

        gtkIconAccent = lib.mkOption {
          type = lib.types.str;
          default = "sapphire";
          description = "Catppuccin GTK icon accent.";
        };

        yaziAccent = lib.mkOption {
          type = lib.types.str;
          default = "blue";
          description = "Catppuccin Yazi accent.";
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
