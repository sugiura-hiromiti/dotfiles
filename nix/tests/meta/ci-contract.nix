{ lib, pkgs }:
let
  # The workflows that the CI generates from a fake registry. The fake
  # `defaultTarget` names the Host and the target it is asked for, so that a
  # command shows which Host the CI chose. The fake `nixVersionFor` names the
  # platform it is asked for, so that an install step shows whose Nix it
  # installs.
  workflowsFor =
    hosts:
    (import ../../ci {
      inherit lib hosts;
      defaultTarget = { target, hostName }: "${hostName}-${target}";
      nixVersionFor = system: "fake-${system}";
      readyNixosTargetEntries = [
        {
          name = "arm-target";
          config.system = "aarch64-linux";
        }
        {
          name = "x86-target";
          config.system = "x86_64-linux";
        }
      ];
    }).workflows;
  linuxHost.system = "aarch64-linux";
  # The first Host by name is not Darwin. Of the two Darwin Hosts, the one
  # with the earlier name is the representative, and its system is used.
  workflows = workflowsFor {
    linux-box = linuxHost;
    mac-a.system = "x86_64-darwin";
    mac-b.system = "aarch64-darwin";
  };
  commands = job: map (step: step.run) (lib.filter (step: step ? run) job.steps);
  darwinCommands = generated: commands generated.".github/workflows/ci.yml".jobs.darwin;
  # The installer URL of each step of a job that installs Nix.
  installs =
    job:
    map (step: step."with".install_url or null) (
      lib.filter (step: lib.hasPrefix "cachix/install-nix-action@" (step.uses or "")) job.steps
    );
  release = system: [ "https://releases.nixos.org/nix/nix-fake-${system}/install" ];
  fails = value: !(builtins.tryEval (builtins.deepSeq value true)).success;
  evaluation = ''
    nix eval --no-update-lock-file --raw .#checks.aarch64-linux.non-vm.drvPath
    nix eval --no-update-lock-file --option allow-import-from-derivation false --raw .#checks.aarch64-linux.meta-installer-e2e-vm.drvPath
    nix eval --no-update-lock-file --raw .#nixosConfigurations.arm-target.config.system.build.toplevel.drvPath
    nix eval --no-update-lock-file --raw .#nixosConfigurations.x86-target.config.system.build.toplevel.drvPath
    nix flake check --no-build --no-update-lock-file .
  '';
  universal = [
    evaluation
    "nix build --no-update-lock-file --print-build-logs .#checks.aarch64-linux.non-vm"
  ];
  linuxJobs = [
    workflows.".github/workflows/ci.yml".jobs.linux
    workflows.".github/workflows/full-build.yml".jobs.linux
  ];
  hasThemeCache =
    job:
    let
      install = builtins.elemAt job.steps 1;
      nixConfig = install."with".extra_nix_config or "";
    in
    lib.hasInfix "extra-substituters = https://catppuccin.cachix.org" nixConfig
    && lib.hasInfix "extra-trusted-public-keys = catppuccin.cachix.org-1:noG/4HkbhJb+lUAdKrph6LaozJvAeEEZj4N732IysmU=" nixConfig;
in
assert lib.all hasThemeCache linuxJobs;
assert commands workflows.".github/workflows/ci.yml".jobs.linux == universal;
assert commands workflows.".github/workflows/full-build.yml".jobs.linux == universal;
assert
  darwinCommands workflows == [
    "nix build --no-update-lock-file .#checks.x86_64-darwin.build-darwin-mac-a-darwin .#checks.x86_64-darwin.build-home-mac-a-home"
  ];
# Every job installs the Nix release of the platform whose outputs it
# evaluates or builds.
assert
  lib.mapAttrs (_: workflow: lib.mapAttrs (_: installs) workflow.jobs) workflows == {
    ".github/workflows/ci.yml" = {
      linux = release "aarch64-linux";
      darwin = release "x86_64-darwin";
      generated-workflows = release "aarch64-linux";
    };
    ".github/workflows/full-build.yml" = {
      linux = release "aarch64-linux";
      darwin = release "x86_64-darwin";
    };
  };
# A registry without a Darwin Host stops the Darwin job.
assert fails (
  darwinCommands (workflowsFor {
    linux-box = linuxHost;
  })
);
pkgs.runCommandLocal "ci-contract-test" { } ''touch "$out"''
