{
  lib,
  preservation,
  pkgs,
  self,
  targetConfigNames,
  disko,
  nixpkgs,
  layers,
}:
let
  mkLintCheck =
    name: package: command:
    pkgs.runCommandLocal "${name}-check"
      {
        nativeBuildInputs = [
          package
        ];
        src = self.outPath;
      }
      ''
        cd "$src"
        ${command}
        touch "$out"
      '';

  configurationOutputs = import ./lib/configuration-outputs.nix;

  mkBuildChecks =
    kind: names:
    let
      inherit (configurationOutputs.${kind}) flakeOutput derivation;
    in
    lib.listToAttrs (
      map (target: {
        name = "build-${kind}-${target}";
        value = derivation self.${flakeOutput}.${target};
      }) names
    );

  nixosConfigNames = targetConfigNames.nixos or [ ];
  homeConfigNames = targetConfigNames.home or [ ];
  darwinConfigNames = targetConfigNames.darwin or [ ];
  # The base units that make the part of a NixOS configuration that the
  # installer relies on, with the units whose entries they read. The tests of
  # the installer make configurations of them, in place (`installerModules`)
  # and in the flake that the end-to-end test installs from
  # (`installerFiles`), as the configurations take the units from the layers.
  installerUnits = lib.getAttrs [
    "hardware"
    "identity"
    "impermanence"
    "networking"
    "paths"
    "preservation"
    "remote-access"
    "storage"
    "users"
  ] layers.base;
  installerModules = lib.concatMap (unit: unit.common ++ unit.nixos) (lib.attrValues installerUnits);
  # The files of the repository that this flake reads, by their path in the
  # repository: the units, the mechanism that reads them, and what the
  # installer reads of a configuration. A file missing here stops the
  # end-to-end test.
  installerFiles = {
    "nix/loader" = ./loader;
    "nix/library" = ./library;
    "nix/installer/metadata.nix" = ./installer/metadata.nix;
  }
  // lib.mapAttrs' (
    name: _: lib.nameValuePair "nix/layers/base/${name}" (./layers/base + "/${name}")
  ) installerUnits;
  # The hand-written tests, which run on Linux only. A test that only
  # evaluates gives the same result on every platform, and fakes the platform
  # where it tests Darwin; the other tests run Linux programs and VMs.
  tests = import ./lib/test-tree.nix { inherit lib; } {
    root = ../.;
    groups = {
      # A meta test builds what it needs from fixtures, not from the real
      # units.
      meta = {
        directory = ./tests/meta;
        forbidden = [ ./layers ];
      };
    };
    args = {
      inherit
        lib
        pkgs
        self
        nixpkgs
        disko
        preservation
        installerModules
        installerFiles
        ;
      # The layout of the disk, which the base unit `storage` holds. The
      # installer's tests give it to the installer.
      inherit (layers.base.storage.values) layout;
    };
  };
in
{
  deadnix = mkLintCheck "deadnix" pkgs.deadnix "deadnix --fail .";
  statix = mkLintCheck "statix" pkgs.statix "statix check .";
}
// mkBuildChecks "home" homeConfigNames
// mkBuildChecks "nixos" nixosConfigNames
// mkBuildChecks "darwin" darwinConfigNames
// (import ./apps/update/tests { inherit lib pkgs; })
// (import ./apps/build-installer/tests { inherit lib pkgs; })
// (import ./apps/drv-paths/tests { inherit lib pkgs; })
// lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux (
  tests.nonVm
  // tests.vm
  // {
    # The installer can install every NixOS configuration, of each system. No
    # other output evaluates this, and the installer does it on the machine. It
    # only evaluates, so it runs on Linux only, like `tests`.
    installer-metadata = pkgs.writeText "installer-metadata.json" (
      builtins.toJSON self.installerMetadata
    );
  }
)
