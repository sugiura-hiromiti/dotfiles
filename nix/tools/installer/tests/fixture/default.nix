# installer のテストが共有するもの。installer が当てにする単位でできた NixOS の
# 構成（`target.nix`）と、その構成を 1 つ持つ flake がある。end-to-end の
# テストは、この flake の構成を入れる。
{
  lib,
  pkgs,
  inputs,
  layers,
  # このリポジトリ。
  source,
}:
let
  inherit (inputs)
    disko
    flake-parts
    nixpkgs
    preservation
    ;
  inherit (pkgs.stdenv.hostPlatform) system;
  target = "e2e--deployment-qemu";
  facterRelativePath = "nix/layers/hosts/e2e/deployments/qemu/facter.json";
  report = ./facter.json;
  # installer が当てにする単位。
  programs = lib.getAttrs [
    "disko"
    "impermanence"
    "preservation"
  ] layers.programs;
  base = lib.getAttrs [ "users" ] layers.base.nixos;
  modules = import ./target.nix {
    inherit lib report;
    layers = {
      inherit programs;
      base.nixos = base;
    };
  };
  # flake が、このリポジトリから持つもの。リポジトリの中の path で引く。
  # 1 つずつ別に写すので、ほかの file が変わっても、flake は変わらない。
  files =
    lib.genAttrs
      (
        [
          "nix/library"
          "nix/loader"
          "nix/tools/installer/metadata.nix"
          "nix/tools/installer/tests/fixture/target.nix"
        ]
        ++ map (name: "nix/layers/programs/${name}") (lib.attrNames programs)
        ++ map (name: "nix/layers/base/nixos/${name}.nix") (lib.attrNames base)
      )
      (
        path:
        builtins.path {
          path = "${source}/${path}";
          name = baseNameOf path;
        }
      );
  # input は、lock した store の path にする。network から取らずに済み、
  # pure な評価でも使える。
  flake = pkgs.writeText "e2e-flake.nix" ''
    {
      inputs = {
        disko = {
          url = "path:${disko}";
          inputs.nixpkgs.follows = "nixpkgs";
        };
        flake-parts = {
          url = "path:${flake-parts}";
          inputs.nixpkgs-lib.follows = "nixpkgs";
        };
        nixpkgs.url = "path:${nixpkgs}";
        preservation.url = "path:${preservation}";
      };
      outputs = inputs@{ self, flake-parts, ... }:
        flake-parts.lib.mkFlake { inherit inputs; }
          ({ lib, config, ... }:
            let
              report = ./${facterRelativePath};
            in
            {
              systems = [ "${system}" ];
              # このリポジトリの単位を、本物の構成と同じように、仕組みで読む。
              imports = [ ./nix/loader ];
              flake = {
                nixosConfigurations.${target} = lib.nixosSystem {
                  system = "${system}";
                  modules = import ./nix/tools/installer/tests/fixture/target.nix {
                    inherit lib report;
                    inherit (config) layers;
                  };
                };
                installerMetadata.${target} = import ./nix/tools/installer/metadata.nix {
                  inherit lib report;
                  inherit (config) library;
                  configuration = self.nixosConfigurations.${target};
                };
              };
            });
    }
  '';
  locked = input: {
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
  lock = pkgs.writeText "e2e-flake.lock" (
    builtins.toJSON {
      nodes = {
        root.inputs = lib.genAttrs [
          "disko"
          "flake-parts"
          "nixpkgs"
          "preservation"
        ] lib.id;
        disko = locked disko // {
          inputs.nixpkgs = [ "nixpkgs" ];
        };
        flake-parts = locked flake-parts // {
          inputs.nixpkgs-lib = [ "nixpkgs" ];
        };
        nixpkgs = locked nixpkgs;
        preservation = locked preservation;
      };
      root = "root";
      version = 7;
    }
  );
in
{
  inherit
    system
    target
    facterRelativePath
    report
    modules
    ;
  efiArch = lib.toUpper pkgs.stdenv.hostPlatform.efiArch;
  host = "e2e";
  primaryAccount = "operator";
  targetAlias = programs.disko.values.layout.installerDisk;
  # 入れる構成とほぼ同じもの。その build に要るものを、前もって ISO に
  # 入れておくので、入れるときに network が要らない。
  seedTarget = lib.nixosSystem {
    inherit system;
    modules = modules ++ [
      # 本物の報告は、QEMU の virtio の display を見つけて、graphics を
      # 有効にする。
      { hardware.graphics.enable = true; }
    ];
  };
  source = pkgs.runCommand "dotfiles-installer-e2e-source" { } ''
    mkdir -p "$out/${dirOf facterRelativePath}"
    cp ${flake} "$out/flake.nix"
    cp ${lock} "$out/flake.lock"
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
}
