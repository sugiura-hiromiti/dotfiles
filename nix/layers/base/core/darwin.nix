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
          description = "nix-darwin の基本の設定をするかどうか。";
        };

        stateVersion = lib.mkOption {
          type = lib.types.int;
          default = 6;
          description = "system の state version。";
        };
      };

      config = lib.mkIf cfg.enable {
        nix = {
          enable = lib.mkDefault true;
          linux-builder = {
            enable = true;
            # Virtualization.framework で動き、x86_64-linux のための Rosetta も
            # そこから受け取る。guest の中の設定を変えると、
            # cache.nixos.org にあるものを使えず、build に Linux の builder が
            # 要る。CI の macOS の runner には、それがない。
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
            # どちらも、VM を動かす macOS の側の設定なので、guest は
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
