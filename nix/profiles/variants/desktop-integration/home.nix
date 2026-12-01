{
  hasGui ? false,
  lib,
  pkgs,
  ...
}:
{
  dotfiles.features.desktopIntegration = {
    enable = lib.mkDefault (hasGui && pkgs.stdenv.hostPlatform.isLinux);
    browser.provider = lib.mkDefault "glide";
    # This variant reaches only GUI sessions. Linux keeps the terminal chooser;
    # Darwin leaves the FileChooser to the OS.
    fileChooser.provider = lib.mkIf pkgs.stdenv.hostPlatform.isLinux (lib.mkDefault "termfilechooser");
  };
}
