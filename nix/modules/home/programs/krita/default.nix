{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
  cfg = config.dotfiles.programs.krita;
in
{
  imports = [
    (mkProgram {
      name = "krita";
      description = "krita painting application";
      gui = true;
    })
  ];
  config = lib.mkIf cfg.active {
    assertions = [
      {
        assertion = pkgs.stdenv.hostPlatform.isLinux;
        message = "dotfiles.programs.krita is Linux-only; Darwin installs Krita with the Homebrew cask in nix/profiles/os/darwin/darwin.nix.";
      }
    ];
    home = {
      packages = [ pkgs.krita ];
    };
  };
}
