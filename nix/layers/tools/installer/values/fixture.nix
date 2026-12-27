# installer のテストが共有するもの。NixOS の構成のうち installer が当てにする
# 部分を作る、base の単位と、機器の報告と、そういう構成を 1 つ持つ
# flake がある。end-to-end のテストは、この flake の構成を入れる。
{
  lib,
  config,
  source,
  nixpkgs,
  disko,
  preservation,
}:
let
  inherit (config.layers.tools.installer.values) fixtureTarget;
  # installer が当てにする単位と、それらが entry を読む単位。
  units = lib.getAttrs [
    "hardware"
    "identity"
    "impermanence"
    "networking"
    "paths"
    "preservation"
    "remote-access"
    "storage"
    "users"
  ] config.layers.base;
  modules = lib.concatMap (unit: unit.common ++ unit.nixos) (lib.attrValues units);
  report = ./facter.json;
  # flake が、このリポジトリから持つもの。リポジトリの中の path で引く。
  # これらの単位と、それを読む仕組みと、構成の module と、
  # installer が構成について読むものがある。ここに file が足りないと、
  # flake のテストが止まる。1 つずつ別に写すので、ほかの file が変わっても、
  # flake は変わらない。
  files =
    lib.genAttrs
      (
        [
          "nix/loader"
          "nix/library"
          "nix/layers/tools/installer/values/fixture-target.nix"
          "nix/layers/tools/installer/values/metadata.nix"
        ]
        ++ map (unit: "nix/layers/base/${unit}") (lib.attrNames units)
      )
      (
        path:
        builtins.path {
          path = "${source}/${path}";
          name = baseNameOf path;
        }
      );
in
{
  layers.tools.installer.values.fixture = {
    inherit modules report;
    flake =
      pkgs:
      let
        system = pkgs.stdenv.hostPlatform.system;
        efiArch = lib.toUpper pkgs.stdenv.hostPlatform.efiArch;
        target = "e2e--deployment-qemu";
        facterRelativePath = "nix/layers/hosts/e2e/deployments/qemu/facter.json";
        seedTarget = nixpkgs.lib.nixosSystem {
          inherit system;
          modules = modules ++ [
            fixtureTarget
            {
              dotfiles.base.hardware = { inherit report; };
              # 本物の報告は、QEMU の virtio の display を見つけて、
              # graphics を有効にする。その build に要るものを、
              # 前もって ISO に入れておくので、切り替えに network が要らない。
              hardware.graphics.enable = true;
            }
          ];
        };
        mkPathInput = input: {
          locked = {
            lastModified = 0;
            inherit (input) narHash;
            path = toString input;
            type = "path";
          };
          original = {
            path = toString input;
            type = "path";
          };
        };
        fixtureLock = {
          nodes = {
            root.inputs = {
              nixpkgs = "nixpkgs";
              disko = "disko";
              preservation = "preservation";
            };
            nixpkgs = mkPathInput nixpkgs;
            disko = (mkPathInput disko) // {
              inputs.nixpkgs = [ "nixpkgs" ];
            };
            preservation = mkPathInput preservation;
          };
          root = "root";
          version = 7;
        };
        fixtureLockFile = pkgs.writeText "e2e-flake.lock" (builtins.toJSON fixtureLock);
        # input は、lock した store の path にする。check が pin している
        # module の source をそのまま使うので、network から別の input の組を
        # 取らずに済み、pure な flake の評価でも使える。
        fixtureFlake = pkgs.writeText "e2e-flake.nix" ''
          {
            inputs = {
              nixpkgs.url = "path:${nixpkgs}";
              disko = {
                url = "path:${disko}";
                inputs.nixpkgs.follows = "nixpkgs";
              };
              preservation.url = "path:${preservation}";
            };
            outputs = inputs@{ self, nixpkgs, ... }:
              let
                inherit (nixpkgs) lib;
                # The units that this repository holds, read by the mechanism, as
                # the configurations read the layers.
                layers = (lib.evalModules {
                  modules = [ (import ./nix/loader { inherit lib; } { root = ./.; inherit inputs; }) ];
                }).config.layers;
                installer = layers.tools.installer.values;
                report = self + "/${facterRelativePath}";
              in
              {
                nixosConfigurations.${target} = nixpkgs.lib.nixosSystem {
                  system = "${system}";
                  modules = lib.concatMap (unit: unit.common ++ unit.nixos) (lib.attrValues layers.base) ++ [
                    installer.fixtureTarget
                    { dotfiles.base.hardware = { inherit report; }; }
                  ];
                };
                installerMetadata.${target} = installer.metadata {
                  configuration = self.nixosConfigurations.${target};
                  inherit report;
                };
              };
          }
        '';
      in
      {
        inherit
          system
          efiArch
          facterRelativePath
          seedTarget
          target
          ;
        host = "e2e";
        primaryAccount = "operator";
        source = pkgs.runCommand "dotfiles-installer-e2e-source" { } ''
          mkdir -p "$out/${dirOf facterRelativePath}"
          cp ${fixtureFlake} "$out/flake.nix"
          cp ${fixtureLockFile} "$out/flake.lock"
          ${lib.concatStrings (
            lib.mapAttrsToList (path: file: ''
              mkdir -p "$out/${dirOf path}"
              cp -R ${file} "$out/${path}"
            '') files
          )}
          cp ${report} "$out/${facterRelativePath}"
          printf '#!/bin/sh\nexit 0\n' > "$out/executable-probe"
          chmod +x "$out/executable-probe"
          ln -s executable-probe "$out/symlink-probe"
        '';
      };
  };
}
