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

  options.dotfiles.features.dtm = {
    packages = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      default = with pkgs; [
        dexed
      ];
      description = "DTM packages installed on every supported platform.";
    };

    linuxPackages = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      default =
        with pkgs;
        [
          synthv1
          lsp-plugins
          calf
          helm
          cardinal
        ]
        ++ lib.optionals pkgs.stdenv.hostPlatform.isx86_64 [
          surge-xt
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
        packages =
          cfg.packages
          ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux (
            cfg.linuxPackages ++ lib.optional cfg.jack.enable pkgs.pipewire.jack
          );
        sessionVariables = {
          CLAP_PATH = lib.mkDefault "${config.home.homeDirectory}/.nix-profile/lib/clap";
        };
      };
    }

    (lib.mkIf (pkgs.stdenv.hostPlatform.isLinux && cfg.jack.enable) {
      dotfiles.programs.reaper.packages = [ pkgs.pipewire.jack ];
    })

    (lib.mkIf cfg.geonkick.enable {
      dotfiles.programs.geonkick.requestedBy.dtm = "dotfiles.features.dtm.geonkick.enable selects it";
    })
  ];
}
