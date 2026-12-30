# Homebrew が入れる app。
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
      ] (_: "darwin-apps の app の 1 つ");
    };
}
