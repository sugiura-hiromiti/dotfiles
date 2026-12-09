{
  config,
  lib,
  ...
}:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) implementFeature;
in
implementFeature {
  inherit config;
  name = "desktopIntegration";
  imports = [ ../../shared/features/desktop-integration.nix ];

  # Glide's profiles, which hold its logins. They are kept whichever Browser is
  # selected, because a Host can also enable Glide without selecting it.
  implementation.dotfiles.nixos.preservation.userDirectories = [ ".local/share/glide" ];
}
