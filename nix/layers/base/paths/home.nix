{
  layers.base.paths.home =
    {
      config,
      lib,
      ...
    }:
    let
      cfg = config.dotfiles.base.paths;
    in
    {
      # NixOS と nix-darwin も読む場所は、`common.nix` で宣言する。
      options.dotfiles.base.paths = {
        orgDirectory = lib.mkOption {
          type = lib.types.str;
          default = "${cfg.workspaceRoot}/org";
          description = "Org の file を置く directory。";
        };

        wallpaperDirectory = lib.mkOption {
          type = lib.types.str;
          default = "${cfg.mediaDirectory}/wallpapers";
          description = "壁紙を置く directory。";
        };

        screenshotDirectory = lib.mkOption {
          type = lib.types.str;
          default = "${cfg.mediaDirectory}/screenshots";
          description = "screenshot を保存する directory。";
        };
      };

      config = {
        # Home Manager が自分で導く値ではなく、ほかの target も読む値を使う。
        xdg = {
          inherit (cfg)
            configHome
            dataHome
            stateHome
            cacheHome
            binHome
            ;
        };

        home.sessionVariables = {
          DOTFILES_DOWNLOADS = lib.mkDefault cfg.downloads;
          DOTFILES_MEDIA_DIR = lib.mkDefault cfg.mediaDirectory;
          DOTFILES_WORKSPACE_ROOT = lib.mkDefault cfg.workspaceRoot;
          DOTFILES_ORG_DIRECTORY = lib.mkDefault cfg.orgDirectory;
          DOTFILES_SCREENSHOT_DIR = lib.mkDefault cfg.screenshotDirectory;
        };
      };
    };
}
