# Feature の darwin-apps。Darwin の desktop の app。Home の部分は、
# Nix が入れる app を要求し、nix-darwin の部分は、Homebrew が入れる app を
# 要求する。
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
