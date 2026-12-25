{
  lib,
  pkgs,
  nixpkgs,
  disko,
  preservation,
  # The modules of the units that the fixture's flake reads from the
  # repository it installs from.
  bootstrapModules,
}:
let
  system = pkgs.stdenv.hostPlatform.system;
  efiArch = lib.toUpper pkgs.stdenv.hostPlatform.efiArch;
  target = "e2e--deployment-qemu";
  facterRelativePath = "nix/profiles/hosts/e2e/deployments/qemu/facter.json";
  seedReport = ./facter.json;
  seedTarget = nixpkgs.lib.nixosSystem {
    inherit system;
    modules = [
      (import ../../../configurations/nixos-bootstrap.nix {
        inherit preservation;
        hostConfig = {
          accounts.primary = "operator";
          facterPath = seedReport;
        };
      })
    ]
    ++ bootstrapModules
    ++ [
      ./target.nix
      {
        # The real report detects QEMU's virtio display and enables graphics.
        # Seed its build closure in the ISO so that transition stays offline.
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
  # Locked store-path inputs reuse the check's pinned module sources without a
  # second network graph, while remaining valid under pure flake evaluation.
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
      outputs = inputs@{ self, nixpkgs, disko, preservation }:
        let
          inherit (nixpkgs) lib;
          # The units that this repository holds, read by the mechanism, as
          # the configurations read the layers.
          layers = (lib.evalModules {
            modules = [ (import ./nix/loader { inherit lib; } { root = ./.; inherit inputs; }) ];
          }).config.layers;
        in
        {
          nixosConfigurations.${target} = nixpkgs.lib.nixosSystem {
            system = "${system}";
            modules = [
              (import ./nix/configurations/nixos-bootstrap.nix {
                inherit preservation;
                hostConfig = {
                  accounts.primary = "operator";
                  facterPath = self + "/${facterRelativePath}";
                };
              })
            ]
            ++ lib.concatMap (unit: unit.common ++ unit.nixos) (lib.attrValues layers.base)
            ++ [ ./target.nix ];
          };
        };
    }
  '';
  source = pkgs.runCommand "dotfiles-installer-e2e-source" { } ''
    mkdir -p "$out/nix/profiles/hosts/e2e/deployments/qemu"
    cp ${fixtureFlake} "$out/flake.nix"
    cp ${fixtureLockFile} "$out/flake.lock"
    ${lib.concatStrings (
      lib.mapAttrsToList (path: file: ''
        mkdir -p "$out/${dirOf path}"
        cp -R ${file} "$out/${path}"
      '') (import ../../../configurations/nixos-bootstrap-files.nix)
    )}
    cp ${./target.nix} "$out/target.nix"
    cp ${seedReport} "$out/${facterRelativePath}"
    printf '#!/bin/sh\nexit 0\n' > "$out/executable-probe"
    chmod +x "$out/executable-probe"
    ln -s executable-probe "$out/symlink-probe"
  '';
in
{
  inherit
    system
    efiArch
    facterRelativePath
    seedReport
    seedTarget
    source
    fixtureLock
    target
    ;
  host = "e2e";
  primaryAccount = "operator";
}
