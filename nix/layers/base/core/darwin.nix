{
  layers.base.core.darwin =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      nix = {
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
        stateVersion = 6;
        primaryUser = lib.mkDefault config.dotfiles.base.identity.account;
      };
    };
}
