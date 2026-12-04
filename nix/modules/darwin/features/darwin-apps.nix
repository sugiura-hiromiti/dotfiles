# The Darwin implementation of darwinApps: the applications that Homebrew
# installs. The Home implementation installs the ones from Nix.
{
  config,
  lib,
  ...
}:
let
  cfg = config.dotfiles.features.darwinApps;
in
{
  imports = [ ../../shared/features/darwin-apps.nix ];

  config = lib.mkIf cfg.active {
    dotfiles.darwin.homebrew = {
      enable = lib.mkDefault true;
      casks = [
        "raycast"
        "homerow"
        "docker-desktop"
        "BarutSRB/tap/omniwm"
        "krita"
        "obs"
        "distroav/tap/distroav"
      ];
      taps = [
        "BarutSRB/tap"
        "distroav/tap"
      ];
    };
  };
}
