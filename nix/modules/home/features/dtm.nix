{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) implementFeature;
  cfg = config.dotfiles.features.dtm;
  inherit (pkgs.stdenv.hostPlatform) isLinux isx86_64;
  # The plugins, each a Program, and whether dtm requests it on this platform.
  plugins = {
    dexed = true;
    synthv1 = isLinux;
    lsp-plugins = isLinux;
    calf = isLinux;
    helm = isLinux;
    cardinal = isLinux;
    surge-xt = isLinux && isx86_64;
  };
in
implementFeature {
  inherit config;
  name = "dtm";
  imports = [ ../../shared/features/dtm.nix ];

  options.dotfiles.features.dtm = {
    linuxPackages = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      default =
        with pkgs;
        lib.optionals pkgs.stdenv.hostPlatform.isx86_64 [
          vital
          bristol
        ];
      description = "DTM packages installed only on Linux.";
    };

    geonkick.enable = lib.mkOption {
      type = lib.types.bool;
      default = pkgs.stdenv.hostPlatform.isLinux;
      defaultText = lib.literalExpression "pkgs.stdenv.hostPlatform.isLinux";
      description = "Whether to install Geonkick with the repository-managed configuration.";
    };
  };

  implementation = lib.mkMerge [
    {
      dotfiles.programs.reaper.requestedBy.dtm = "REAPER is the DAW of dtm";

      home = {
        packages = lib.optionals pkgs.stdenv.hostPlatform.isLinux (
          cfg.linuxPackages ++ lib.optional cfg.jack.enable pkgs.pipewire.jack
        );
      };
    }

    {
      dotfiles.programs = lib.mapAttrs (
        _: requested: lib.mkIf requested { requestedBy.dtm = "it is one of the plugins of dtm"; }
      ) plugins;
    }

    (lib.mkIf (pkgs.stdenv.hostPlatform.isLinux && cfg.jack.enable) {
      dotfiles.programs.reaper.packages = [ pkgs.pipewire.jack ];
    })

    (lib.mkIf cfg.geonkick.enable {
      dotfiles.programs.geonkick.requestedBy.dtm = "dotfiles.features.dtm.geonkick.enable selects it";
    })
  ];
}
