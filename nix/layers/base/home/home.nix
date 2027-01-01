{
  config,
  identity,
  library,
  pkgs,
  ...
}:
let
  inherit (identity) account;
  directories = library.directories.under config.home.homeDirectory;
in
{
  stateVersion = "26.11";
  username = account;
  homeDirectory =
    if pkgs.stdenv.hostPlatform.isDarwin then "/Users/${account}" else "/home/${account}";
  sessionVariables = {
    DOTFILES_DOWNLOADS = directories.downloads;
    DOTFILES_MEDIA_DIR = directories.media;
    DOTFILES_WORKSPACE_ROOT = directories.workspace;
    DOTFILES_ORG_DIRECTORY = directories.org;
    DOTFILES_SCREENSHOT_DIR = directories.screenshots;
  };
}
