# Nix が入れる app。
{
  layers.features.darwin-apps.home =
    { lib, ... }:
    {
      dotfiles.features.darwin-apps.requests = lib.genAttrs [
        "betterdisplay"
        "ghostty"
        "omniwm"
      ] (_: "darwin-apps の app の 1 つ");
    };
}
