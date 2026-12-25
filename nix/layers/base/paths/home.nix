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
      # dotfiles.base.paths is the home-layout contract. Host/profile modules may
      # override these options, while program modules should consume them instead
      # of hard-coding local directory rules. `downloads`, `mediaDirectory` and
      # `workspaceRoot` are declared with the repository in `common.nix`, which
      # the NixOS preservation also reads.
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

      config.home.sessionVariables = {
        DOTFILES_DOWNLOADS = lib.mkDefault cfg.downloads;
        DOTFILES_MEDIA_DIR = lib.mkDefault cfg.mediaDirectory;
        DOTFILES_WORKSPACE_ROOT = lib.mkDefault cfg.workspaceRoot;
        DOTFILES_ORG_DIRECTORY = lib.mkDefault cfg.orgDirectory;
        DOTFILES_SCREENSHOT_DIR = lib.mkDefault cfg.screenshotDirectory;
      };
    };
}
