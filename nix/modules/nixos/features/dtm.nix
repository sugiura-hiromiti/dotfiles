{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) implementFeature;
  cfg = config.dotfiles.features.dtm;
in
implementFeature {
  inherit config;
  name = "dtm";
  imports = [ ../../shared/features/dtm.nix ];

  options.dotfiles.features.dtm.packages = lib.mkOption {
    type = lib.types.listOf lib.types.package;
    default = with pkgs; [
      jack2
      jack-example-tools
    ];
    description = "System-level DTM audio packages.";
  };

  implementation = {
    environment.systemPackages = cfg.packages ++ lib.optional cfg.jack.enable pkgs.pipewire.jack;

    dotfiles.nixos.audio = {
      alsaTuning.enable = lib.mkDefault true;
      buffer.enable = lib.mkDefault true;
    };
  };
}
