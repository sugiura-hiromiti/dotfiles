{ lib, pkgs }:
let
  # The workflows that the CI generates from fake Hosts. The fake
  # `defaultTarget` names the Host and the target it is asked for, so that an
  # attribute shows which Host the CI chose. The fake `nixVersionFor` names
  # the platform it is asked for, so that an install step shows whose Nix it
  # installs.
  workflowsFor =
    hosts:
    (import ../../ci {
      inherit lib hosts;
      defaultTarget = { target, hostName }: "${hostName}-${target}";
      nixVersionFor = system: "fake-${system}";
    }).workflows;
  linuxHost.system = "aarch64-linux";
  # The first Host by name is not Darwin. Of the two Darwin Hosts, the one
  # with the earlier name is the representative, and its system is used.
  workflows = workflowsFor {
    linux-box = linuxHost;
    mac-a.system = "x86_64-darwin";
    mac-b.system = "aarch64-darwin";
  };
  ci = workflows.".github/workflows/ci.yml".jobs;
  fullBuild = workflows.".github/workflows/full-build.yml".jobs;
  fails = value: !(builtins.tryEval (builtins.deepSeq value true)).success;
  # The installer URL of each step of a job that installs Nix.
  installs =
    job:
    map (step: step."with".install_url or null) (
      lib.filter (step: lib.hasPrefix "cachix/install-nix-action@" (step.uses or "")) job.steps
    );
  release = system: [ "https://releases.nixos.org/nix/nix-fake-${system}/install" ];
  # What a job does: where it runs, the jobs it waits for and what it hands
  # on, its matrix, the Nix it installs, and its commands.
  shape = job: {
    inherit (job) runs-on;
    needs = job.needs or [ ];
    outputs = job.outputs or { };
    strategy = job.strategy or null;
    nix = installs job;
    steps = map (step: removeAttrs step [ "name" ]) (lib.filter (step: step ? run) job.steps);
  };
  matrix = attr: {
    fail-fast = false;
    matrix = { inherit attr; };
  };
  # The command of a job for one attribute of a matrix.
  forAttr = command: {
    env.ATTR = "\${{ matrix.attr }}";
    run = ''${command} ".#$ATTR"'';
  };
  build = forAttr "nix build --no-update-lock-file --print-build-logs";
  # The jobs of a platform: the list job reads the jobs of `system` from the
  # flake, and the build and evaluate jobs get one job for each of them.
  platformJobs =
    platform: runs-on: system:
    let
      list = "${platform}-list";
      listed = kind: "\${{ fromJSON(needs.${list}.outputs.jobs).${kind} }}";
    in
    {
      ${list} = {
        inherit runs-on;
        needs = [ ];
        outputs.jobs = "\${{ steps.list.outputs.jobs }}";
        strategy = null;
        nix = release system;
        steps = [
          {
            id = "list";
            run = ''
              jobs=$(nix eval --no-update-lock-file --json .#ciJobs.${system})
              echo "jobs=$jobs" >> "$GITHUB_OUTPUT"
            '';
          }
        ];
      };
      "${platform}-build" = {
        inherit runs-on;
        needs = [ list ];
        outputs = { };
        strategy = matrix (listed "build");
        nix = release system;
        steps = [ build ];
      };
      "${platform}-evaluate" = {
        inherit runs-on;
        needs = [ list ];
        outputs = { };
        strategy = matrix (listed "evaluate");
        nix = release system;
        steps = [ (forAttr "nix eval --no-update-lock-file --raw") ];
      };
    };
  linuxJobs = platformJobs "linux" "ubuntu-24.04-arm" "aarch64-linux";
  # The jobs that `ci.yml` runs besides the Linux jobs.
  ciOnlyJobs = {
    darwin-build = {
      runs-on = "macos-latest";
      needs = [ ];
      outputs = { };
      strategy = matrix [
        "checks.x86_64-darwin.build-darwin-mac-a-darwin"
        "checks.x86_64-darwin.build-home-mac-a-home"
      ];
      nix = release "x86_64-darwin";
      steps = [ build ];
    };
    generated-workflows = {
      runs-on = "ubuntu-24.04-arm";
      needs = [ ];
      outputs = { };
      strategy = null;
      nix = release "aarch64-linux";
      steps = [
        {
          run = ''
            nix run --no-update-lock-file .#render-workflows
            git diff --exit-code -- .github/workflows
          '';
        }
      ];
    };
  };
  hasThemeCache =
    job:
    let
      install = builtins.elemAt job.steps 1;
      nixConfig = install."with".extra_nix_config or "";
    in
    lib.hasInfix "extra-substituters = https://catppuccin.cachix.org" nixConfig
    && lib.hasInfix "extra-trusted-public-keys = catppuccin.cachix.org-1:noG/4HkbhJb+lUAdKrph6LaozJvAeEEZj4N732IysmU=" nixConfig;
  # The jobs of a system that a fake flake gives. Its values are never read.
  jobsFor =
    system: outputs:
    import ../../ci/jobs.nix {
      inherit lib outputs system;
    };
  flake = {
    checks = {
      aarch64-linux = {
        non-vm.entries = {
          lint = null;
          "a.b" = null;
        };
        lint = null;
        "a.b" = null;
        boot-vm = null;
      };
      aarch64-darwin = {
        non-vm.entries.lint = null;
        lint = null;
      };
      x86_64-linux.non-vm.entries = { };
    };
    packages.aarch64-linux.tool = null;
    installers.aarch64-linux.machine = null;
    devShells.aarch64-darwin.default = null;
    apps.aarch64-linux.run = null;
    formatter.aarch64-darwin = null;
    nixosConfigurations.machine = null;
  };
  machine = "nixosConfigurations.machine.config.system.build.toplevel.drvPath";
in
# On a push or a pull request, CI runs the Linux jobs of `aarch64-linux`,
# builds the default darwin and home targets of the representative Darwin
# Host, and checks the generated workflows.
assert lib.mapAttrs (_: shape) ci == linuxJobs // ciOnlyJobs;
# The full build adds the Darwin jobs of the representative Host's system.
assert
  lib.mapAttrs (_: shape) fullBuild
  == linuxJobs // platformJobs "darwin" "macos-latest" "x86_64-darwin";
assert lib.all hasThemeCache (
  lib.filter (job: job.runs-on == "ubuntu-24.04-arm") (lib.attrValues ci ++ lib.attrValues fullBuild)
);
# Without a Darwin Host, the Darwin jobs stop.
assert lib.all fails (
  map (workflow: workflow.jobs.darwin-build) (
    lib.attrValues (workflowsFor {
      linux-box = linuxHost;
    })
  )
);
# CI builds the checks that `non-vm` collects, and evaluates the other checks
# and outputs. The jobs of a Linux system evaluate the NixOS configurations.
# A name that an attribute path cannot hold as it is gets quotes.
assert
  jobsFor "aarch64-linux" flake == {
    build = [
      ''checks.aarch64-linux."a.b"''
      "checks.aarch64-linux.lint"
    ];
    evaluate = [
      "checks.aarch64-linux.boot-vm.drvPath"
      "packages.aarch64-linux.tool.drvPath"
      "apps.aarch64-linux.run.program"
      "installers.aarch64-linux.machine.drvPath"
      machine
    ];
  };
assert
  jobsFor "aarch64-darwin" flake == {
    build = [ "checks.aarch64-darwin.lint" ];
    evaluate = [
      "devShells.aarch64-darwin.default.drvPath"
      "formatter.aarch64-darwin.drvPath"
    ];
  };
assert
  jobsFor "x86_64-linux" flake == {
    build = [ ];
    evaluate = [ machine ];
  };
# Checks without `non-vm` stop the jobs, which would build none of them.
assert fails (
  jobsFor "aarch64-linux" {
    checks.aarch64-linux.lint = null;
  }
);
pkgs.runCommandLocal "ci-contract-test" { } ''touch "$out"''
