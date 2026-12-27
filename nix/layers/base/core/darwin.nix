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
      };

      config = lib.mkIf cfg.enable {
        nix = {
          enable = lib.mkDefault true;
          linux-builder = {
            enable = true;
            # guest は Virtualization.framework で動き、x86_64-linux のための
            # Rosetta もそこから受け取る。中の設定は変えず、
            # cache.nixos.org にある guest をそのまま使う。変えると、
            # Linux の builder でしか build できない guest になり、
            # CI の macOS の runner には、その builder がない。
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
            # memory を割り当て、data disk を作るのは、
            # VM を動かす macOS のほうなので、これらを書いても guest は
            # 変わらない。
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
          primaryUser = lib.mkDefault config.dotfiles.base.identity.account;
        };
      };
    };
}
