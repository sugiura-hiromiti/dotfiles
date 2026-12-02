{
  lib,
  pkgs,
  ...
}:
{
  # Only GUI sessions list this variant (runtime-contexts.nix), so the defaults
  # below need no GUI check.
  dotfiles.features.desktopIntegration = {
    enable = lib.mkDefault pkgs.stdenv.hostPlatform.isLinux;
    browser.provider = lib.mkDefault "glide";
    # Linux keeps the terminal chooser; Darwin leaves the FileChooser to the OS.
    fileChooser.provider = lib.mkIf pkgs.stdenv.hostPlatform.isLinux (lib.mkDefault "termfilechooser");
  };
}
