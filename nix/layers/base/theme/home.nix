# Catppuccin and the pointer cursor of every Home configuration. The flavor
# comes from the `common` class of this unit (`dotfiles.base.theme.flavor`).
# The upstream catppuccin module is imported here; the Programs that theme
# their app with it, such as kitty, write its options too.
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
