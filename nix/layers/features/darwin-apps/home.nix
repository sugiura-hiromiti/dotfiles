# The Feature darwin-apps: Darwin desktop applications. Its Home requests the
# applications from Nix, and its nix-darwin the ones that Homebrew installs.
{
  layers.features.darwin-apps.home =
    { lib, ... }:
    {
      dotfiles.features.darwin-apps.requests = lib.genAttrs [
        "betterdisplay"
        "ghostty"
      ] (_: "it is one of the apps of darwin-apps");
    };
}
