{
  home-manager,
  lib,
  preservation,
  pkgs,
  self,
  targetConfigNames,
  disko,
  nixosTargetEntries,
  nixpkgs,
  nixos,
  darwin,
  deploymentNixosTargetEntries,
  deploymentDarwinTargetEntries,
  formattingCheck,
  library,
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

  mkEmbeddedHomeManagerCheck =
    entry:
    let
      expectedUsers = lib.optionals (lib.elem "home" entry.config.targets) (
        lib.filter (
          accountName: lib.elem "home" entry.config.accounts.users.${accountName}.targets
        ) entry.config.accountNames
      );
      actualUsers = lib.attrNames self.nixosConfigurations.${entry.name}.config.home-manager.users;
    in
    assert lib.assertMsg (
      actualUsers == expectedUsers
    ) "NixOS target '${entry.name}' embedded Home Manager users do not match Home-eligible accounts";
    pkgs.writeText "embedded-home-manager-${entry.name}" "ok\n";
  embeddedHomeManagerChecks = lib.listToAttrs (
    map (entry: {
      name = "embedded-home-manager-${entry.name}";
      value = mkEmbeddedHomeManagerCheck entry;
    }) nixosTargetEntries
  );
  # The modules that, with `nixos-bootstrap.nix`, make the part of a NixOS
  # configuration that the installer relies on: those that the base units
  # give a NixOS configuration, of the units whose directories the
  # installer's fixture copies (`configurations/nixos-bootstrap-files.nix`).
  # The tests that evaluate the bootstrap take them, as the configurations
  # take them from the layers.
  bootstrapModules =
    let
      files = import ./configurations/nixos-bootstrap-files.nix;
    in
    lib.concatMap (unit: unit.common ++ unit.nixos) (
      lib.attrValues (lib.filterAttrs (name: _: files ? "nix/layers/base/${name}") layers.base)
    );
  # The hand-written tests, which run on Linux only. A test that only
  # evaluates gives the same result on every platform, and fakes the platform
  # where it tests Darwin; the other tests run Linux programs and VMs.
  tests = import ./lib/test-tree.nix { inherit lib; } {
    root = ../.;
    groups = {
      # A meta test builds what it needs from fixtures, not from the real
      # modules, units and Hosts.
      meta = {
        directory = ./tests/meta;
        forbidden = [
          ./modules
          ./layers
          ./profiles/hosts
        ];
      };
      # A behavior test runs something of the real modules: a script against
      # fake commands, or a VM.
      behavior.directory = ./tests/behavior;
    };
    args = {
      inherit
        lib
        pkgs
        self
        nixpkgs
        nixos
        darwin
        disko
        preservation
        home-manager
        deploymentNixosTargetEntries
        deploymentDarwinTargetEntries
        bootstrapModules
        ;
      # The layout of the disk, which the base unit `storage` holds. The
      # installer's tests give it to the installer.
      inherit (layers.base.storage.values) layout;
    };
  };
  linuxTests = lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux tests;
  # The checks that the mechanism makes of the tests of the library, in
  # nix/library/tests, and of the units, in their `tests/`
  # (docs/flake-modules.md 4.5). Like `tests`, they run on Linux only.
  layerTests = lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux (
    import ./loader/checks.nix { inherit lib; } { inherit pkgs library layers; }
  );
  nonVm = {
    treefmt = formattingCheck;
    deadnix = mkLintCheck "deadnix" pkgs.deadnix "deadnix --fail .";
    statix = mkLintCheck "statix" pkgs.statix "statix check .";
  }
  // embeddedHomeManagerChecks
  // mkBuildChecks "home" homeConfigNames
  // mkBuildChecks "nixos" nixosConfigNames
  // mkBuildChecks "darwin" darwinConfigNames
  // (import ./apps/update/tests { inherit lib pkgs; })
  // (import ./apps/build-installer/tests { inherit lib pkgs; })
  // (import ./apps/drv-paths/tests { inherit lib pkgs; })
  // linuxTests.nonVm or { }
  # The tests of the mechanism are beside it. They only evaluate, so they run
  # on Linux only, like `tests`.
  // lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
    loader = import ./loader/tests { inherit lib pkgs; };
  }
  // layerTests.nonVm or { };
  vm = linuxTests.vm or { } // layerTests.vm or { };
in
(lib.removeAttrs nonVm [ "treefmt" ])
// vm
// {
  non-vm = pkgs.linkFarm "non-vm-checks" (
    lib.mapAttrsToList (name: path: { inherit name path; }) nonVm
  );
}
