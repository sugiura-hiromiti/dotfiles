{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.dotfiles.programs.krita;
in
{
  options = {
    dotfiles = {
      programs = {
        krita = {
          enable = lib.mkEnableOption "krita painting application";
        };
      };
    };
  };
  config = lib.mkIf cfg.enable {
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
