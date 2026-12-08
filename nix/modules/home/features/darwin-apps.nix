{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) implementFeature;
  cfg = config.dotfiles.features.darwinApps;
in
implementFeature {
  inherit config;
  name = "darwinApps";
  imports = [ ../../shared/features/darwin-apps.nix ];

  options.dotfiles.features.darwinApps = {
    packages = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      default = lib.optionals pkgs.stdenv.hostPlatform.isDarwin [
        pkgs.betterdisplay
        pkgs.ghostty-bin
      ];
      defaultText = lib.literalExpression ''
        lib.optionals pkgs.stdenv.hostPlatform.isDarwin [
          pkgs.betterdisplay
          pkgs.ghostty-bin
        ]
      '';
      description = "Darwin-specific Home Manager packages.";
    };
  };

  implementation.home.packages = cfg.packages;
}
