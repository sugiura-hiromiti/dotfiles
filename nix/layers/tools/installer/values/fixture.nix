# What the tests of the installer share: the base units that make the part of a
# NixOS configuration that the installer relies on, a report of a machine, and
# a flake with one such configuration, which the end-to-end test installs.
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
  # The units that the installer relies on, and those whose entries these read.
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
  # What the flake has of the repository, by its path there: these units, the
  # mechanism, which reads them, the module of the configuration, and what the
  # installer reads of one. A file missing here stops the tests of the flake.
  # Each is copied on its own, so that no other file changes the flake.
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
