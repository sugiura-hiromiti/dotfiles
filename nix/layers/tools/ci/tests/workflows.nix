# What the workflows run, for fake configurations.
{ lib, config }:
let
  # The workflows of `configurations`. The fake `nixVersionFor` names the
  # platform that it is asked for, so that an install step shows whose Nix it
  # installs.
  workflowsFor =
    configurations:
    (config.layers.tools.ci.values.workflows {
      inherit configurations;
      nixVersionFor = system: "fake-${system}";
    }).workflows;

  # The configurations of `class` of a fake Host on `system`, by name, as the
  # mechanism gives them to the tools, with what the workflows read of one.
  # `defaults` says of each name what is the default of the Host.
  ofHost =
    class: host: system:
    lib.mapAttrs (
      name: default: {
        identity = { inherit host; };
        inherit system default;
        check = "build-${class}-${name}";
      }
    );
  chosen = {
    deployment = true;
    theme = true;
    session = true;
  };
  chosenHome = {
    account = true;
    theme = true;
    session = true;
  };
  linuxHomes = ofHost "home" "linux-box" "aarch64-linux" { linux-box-a = chosenHome; };
  # Two Hosts have a system of nix-darwin. The first configuration by name that
  # has only defaults is the representative, and its platform is used. The
  # Homes of the other Hosts are not built.
  workflows = workflowsFor {
    nixos = ofHost "nixos" "linux-box" "aarch64-linux" { linux-box-vm = chosen; };
    darwin =
      ofHost "darwin" "mac-a" "x86_64-darwin" {
        mac-a-dark = chosen // {
          theme = false;
        };
        mac-a-light = chosen;
        mac-a-lab = chosen // {
          deployment = false;
        };
      }
      // ofHost "darwin" "mac-b" "aarch64-darwin" { mac-b-light = chosen; };
    home =
      linuxHomes
      // ofHost "home" "mac-a" "x86_64-darwin" {
        mac-a-guest = chosenHome // {
          account = false;
        };
        mac-a-me = chosenHome;
        mac-a-me-tty = chosenHome // {
          session = false;
        };
      }
      // ofHost "home" "mac-b" "aarch64-darwin" { mac-b-me = chosenHome; };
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
        "checks.x86_64-darwin.build-darwin-mac-a-light"
        "checks.x86_64-darwin.build-home-mac-a-me"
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
in
{
  layers.tools.ci.tests.workflows =
    # On a push or a pull request, the CI runs the Linux jobs of
    # `aarch64-linux`, builds the representative and the default Home of its
    # Host, and checks the generated workflows.
    assert lib.mapAttrs (_: shape) ci == linuxJobs // ciOnlyJobs;
    # The full build adds the Darwin jobs of the platform of the representative.
    assert
      lib.mapAttrs (_: shape) fullBuild
      == linuxJobs // platformJobs "darwin" "macos-latest" "x86_64-darwin";
    assert lib.all hasThemeCache (
      lib.filter (job: job.runs-on == "ubuntu-24.04-arm") (lib.attrValues ci ++ lib.attrValues fullBuild)
    );
    # Without a configuration of nix-darwin that has only defaults, the Darwin
    # jobs stop.
    assert lib.all fails (
      lib.concatMap
        (
          darwin:
          map (workflow: workflow.jobs.darwin-build) (
            lib.attrValues (workflowsFor {
              inherit darwin;
              home = linuxHomes;
              nixos = { };
            })
          )
        )
        [
          { }
          (ofHost "darwin" "mac" "aarch64-darwin" {
            mac-lab = chosen // {
              deployment = false;
            };
          })
        ]
    );
    pkgs: pkgs.runCommandLocal "ci-workflows-test" { } ''touch "$out"'';
}
