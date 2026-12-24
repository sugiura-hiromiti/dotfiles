{
  layers.base.core.darwin =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.dotfiles.base.core;
    in
    {
      options.dotfiles.base.core = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Whether to configure baseline nix-darwin system settings.";
        };

        stateVersion = lib.mkOption {
          type = lib.types.int;
          default = 6;
          description = "nix-darwin state version for baseline hosts.";
        };

        primaryUser = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = "Primary nix-darwin user. Null leaves system.primaryUser unset.";
        };
      };

      config = lib.mkIf cfg.enable {
        nix = {
          enable = lib.mkDefault true;
          linux-builder = {
            enable = true;
            # Virtualization.framework runs the guest and gives it Rosetta for
            # x86_64-linux. The guest stays the one cache.nixos.org has: a
            # setting inside it would make a guest that only a Linux builder can
            # build, and the macOS runner of the CI has none.
            package = pkgs.darwin.linux-builder-vz;
            systems = lib.unique [
              config.nix.linux-builder.package.nixosConfig.nixpkgs.hostPlatform.system
              "x86_64-linux"
            ];
            supportedFeatures = [
              "kvm"
              "benchmark"
              "big-parallel"
              "nixos-test"
            ];
            # The host gives the VM its memory and creates its data disk, so
            # these leave the guest unchanged.
            config.virtualisation.darwin-builder = {
              memorySize = 8 * 1024;
              diskSize = 256 * 1024;
            };
          };
          settings.experimental-features = [
            "nix-command"
            "flakes"
          ];
        };
        system = {
          inherit (cfg) stateVersion;
        }
        // lib.optionalAttrs (cfg.primaryUser != null) {
          primaryUser = lib.mkDefault cfg.primaryUser;
        };
      };
    };
}
