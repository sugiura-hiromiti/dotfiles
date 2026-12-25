# The nix-darwin part of darwin-apps: the applications that Homebrew installs.
{
  layers.features.darwin-apps.darwin =
    { lib, ... }:
    {
      dotfiles.features.darwin-apps.requests = lib.genAttrs [
        "docker-desktop"
        "homerow"
        "krita"
        "obs"
        "omniwm"
        "raycast"
      ] (_: "it is one of the apps of darwin-apps");
    };
}
