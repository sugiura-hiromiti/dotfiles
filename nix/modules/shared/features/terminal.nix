{ lib, ... }:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) mkFeature;
in
{
  imports = [
    (mkFeature {
      name = "terminal";
      description = "terminal emulator";
      options.provider = lib.mkOption {
        type = lib.types.enum [
          "alacritty"
          "kitty"
          "wezterm"
        ];
        description = "Terminal that the Feature installs, requests and opens in the session.";
      };
    })
  ];
}
