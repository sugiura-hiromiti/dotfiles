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
      # `dotfiles.base.paths` は、home の中の配置についての約束。
      # 上の層はこれらの option を書き換えられ、Program は、directory の規則を
      # 直接書かずに、これらを読む。home directory・リポジトリ・XDG の
      # base directory・`downloads`・`mediaDirectory`・`workspaceRoot` は、
      # NixOS と nix-darwin も読むので、`common.nix` で宣言する。
      options.dotfiles.base.paths = {
        orgDirectory = lib.mkOption {
          type = lib.types.str;
          default = "${cfg.workspaceRoot}/org";
          description = "Directory used by Org configuration.";
        };

        wallpaperDirectory = lib.mkOption {
          type = lib.types.str;
          default = "${cfg.mediaDirectory}/wallpapers";
          description = "Directory containing local wallpaper assets.";
        };

        screenshotDirectory = lib.mkOption {
          type = lib.types.str;
          default = "${cfg.mediaDirectory}/screenshots";
          description = "Directory where screenshot tools save captured images.";
        };
      };

      config = {
        # Home Manager は、これらを自分で `home.homeDirectory` から導き、
        # session に export する。ここでは、ほかの target も読むこの entry に
        # 合わせる。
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
