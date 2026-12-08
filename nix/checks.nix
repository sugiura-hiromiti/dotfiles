{
  catppuccin,
  glide,
  home-manager,
  reaper-flake,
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
  nonVm = {
    deployment-model = import ./tests/system/deployment.nix {
      inherit
        lib
        pkgs
        nixpkgs
        nixos
        darwin
        ;
      nixosTargetEntries = deploymentNixosTargetEntries;
      darwinTargetEntries = deploymentDarwinTargetEntries;
    };
    meta-constructors = import ./tests/meta/constructors.nix { inherit lib pkgs; };
    meta-host-files = import ./tests/meta/host-files.nix { inherit lib pkgs; };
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
  // lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
    dtm-home = import ./tests/home/dtm.nix {
      inherit
        lib
        pkgs
        home-manager
        reaper-flake
        ;
    };
    dtm-nixos = import ./tests/nixos/dtm.nix { inherit lib pkgs; };
    game-home = import ./tests/home/game.nix { inherit lib pkgs home-manager; };
    media-home = import ./tests/home/media.nix {
      inherit
        lib
        pkgs
        nixpkgs
        home-manager
        catppuccin
        ;
    };
    terminal-home = import ./tests/home/terminal.nix {
      inherit
        lib
        pkgs
        home-manager
        catppuccin
        ;
    };
    game-nixos = import ./tests/nixos/game.nix { inherit lib pkgs preservation; };
    session-gui-nixos = import ./tests/nixos/session-gui.nix { inherit lib pkgs; };
    session-gui-home = import ./tests/home/session-gui.nix { inherit lib pkgs home-manager; };
    session-gui-hosts = import ./tests/system/session-gui.nix { inherit lib pkgs self; };
    desktop-integration-home = import ./tests/home/desktop-integration.nix {
      inherit
        lib
        pkgs
        nixpkgs
        home-manager
        catppuccin
        glide
        ;
    };
    desktop-integration-wrapper = import ./tests/home/desktop-integration-wrapper.nix {
      inherit
        lib
        pkgs
        home-manager
        catppuccin
        ;
    };
    desktop-integration-mime = import ./tests/home/desktop-integration-mime.nix {
      inherit
        lib
        pkgs
        home-manager
        catppuccin
        ;
    };
    desktop-integration-hosts = import ./tests/system/desktop-integration.nix {
      inherit lib pkgs self;
    };
    recovery-boot = import ./tests/nixos/recovery-boot.nix { inherit lib pkgs; };
    auto-rotation = import ./tests/nixos/auto-rotation.nix { inherit lib pkgs; };
    ci-contract = import ./tests/nixos/ci.nix { inherit lib pkgs; };
    installer-runtime = import ./tests/installer/runtime.nix { inherit lib pkgs; };
    installer-iso = import ./tests/installer/iso.nix {
      inherit lib pkgs nixpkgs;
      source = self.outPath;
    };
    installer-fixture = import ./tests/installer/fixture-contract.nix {
      inherit
        lib
        pkgs
        nixpkgs
        disko
        preservation
        ;
    };
    bootstrap = import ./tests/nixos/bootstrap.nix {
      inherit
        lib
        pkgs
        disko
        preservation
        ;
    };
    facter-readiness = import ./tests/nixos/readiness.nix { inherit lib pkgs; };
    impermanence = import ./tests/nixos/impermanence.nix { inherit lib pkgs disko; };
    storage-provisioning = import ./tests/nixos/storage-provisioning.nix { inherit lib pkgs disko; };
    root-device =
      pkgs.runCommandLocal "root-device-test"
        {
          nativeBuildInputs = [
            pkgs.python3
            pkgs.bash
          ];
        }
        ''
          python3 ${./tests/nixos/root-device.py} ${./modules/nixos/features/impermanence/root-device.sh}
          touch "$out"
        '';
  };
  vm = lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
    deployment-identity-vm = import ./tests/nixos/deployment-identity-vm.nix { inherit pkgs; };
    installer-e2e = import ./tests/installer/e2e.nix {
      inherit
        lib
        pkgs
        nixpkgs
        disko
        preservation
        ;
    };
    impermanence-vm = import ./tests/nixos/impermanence-vm.nix {
      inherit
        home-manager
        pkgs
        lib
        disko
        preservation
        ;
    };
  };
in
(lib.removeAttrs nonVm [ "treefmt" ])
// vm
// {
  non-vm = pkgs.linkFarm "non-vm-checks" (
    lib.mapAttrsToList (name: path: { inherit name path; }) nonVm
  );
}
