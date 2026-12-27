# darwin-apps の nix-darwin の部分。Homebrew が入れる app を要求する。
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
