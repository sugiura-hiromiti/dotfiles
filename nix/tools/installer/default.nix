# installer。Host の NixOS の構成 1 つを、ISO から空の disk に入れる。
{
  lib,
  config,
  inputs,
  self,
  nixpkgs,
  ...
}:
let
  inherit (config) layers library;
  inherit (config.configurations) nixos;
  source = self.outPath;
  iso =
    one:
    (import ./iso.nix {
      inherit lib nixpkgs source;
      inherit (one) system;
      inherit (one.identity) host;
      target = one.identity.name;
      primaryAccount = one.identity.account;
      facterRelativePath = one.report;
      targetAlias = layers.programs.disko.values.layout.installerDisk;
    }).config.system.build.isoImage;
in
{
  flake = {
    # NixOS の構成のそれぞれを入れる ISO。platform と、構成の名前で引く。
    # まだ評価できない構成のものもあり、足りない報告は、その installer が作る。
    # `packages` ではなく、別の出力にしてある。`nix develop` は `packages` の
    # 名前も読むので、そこに置くと、単位の誤りで止まってしまう。
    installers = lib.mapAttrs (
      _: ones: lib.listToAttrs (map (one: lib.nameValuePair one.identity.name (iso one)) ones)
    ) (lib.groupBy (one: one.system) (lib.attrValues nixos));
    # installer が、入れることのできる構成のそれぞれについて読むもの。
    # 構成の名前で引く。installer は、これを機器の上で、その機器の報告を加えた
    # source から評価する。
    installerMetadata = lib.mapAttrs (
      _: one:
      import ./metadata.nix {
        inherit lib library;
        inherit (one) configuration;
        report = "${source}/${one.report}";
      }
    ) (lib.filterAttrs (_: one: one.ready) nixos);
  };
  perSystem =
    { pkgs, ... }:
    let
      fixture = import ./tests/fixture {
        inherit
          lib
          pkgs
          inputs
          layers
          source
          ;
      };
    in
    {
      # `nix run .#build-installer` は、NixOS の構成 1 つの ISO を build する。
      # 材料は、実行した場所の checkout で version 管理されている file。
      apps.build-installer = {
        meta.description = "NixOS の構成 1 つを入れる ISO を build する";
        program = toString (
          import ./build-installer.nix {
            inherit lib pkgs;
            installers = lib.mapAttrsToList (name: one: {
              inherit name;
              inherit (one) system default;
              inherit (one.identity) host deployment;
            }) nixos;
          }
        );
      };
      checks = {
        build-installer = import ./tests/build-installer.nix { inherit lib pkgs; };
      }
      // lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
        # 機器の報告がある構成は、どの platform のものも、すべて installer で
        # 入れられること。`installerMetadata` を評価する出力は、ほかにない。
        installer-configurations = pkgs.writeText "installer-metadata.json" (
          builtins.toJSON config.flake.installerMetadata
        );
        installer-metadata = import ./tests/metadata.nix {
          inherit
            lib
            library
            pkgs
            fixture
            ;
        };
        installer-runtime = import ./tests/runtime.nix { inherit lib pkgs; };
        installer-e2e-vm = import ./tests/e2e-vm.nix {
          inherit
            lib
            pkgs
            nixpkgs
            fixture
            ;
        };
      };
    };
}
