{
  lib,
  hosts,
  defaultTarget,
  nixVersionFor,
}:
let
  linuxPlatform = "aarch64-linux";
  checkout = {
    uses = "actions/checkout@v6";
    "with".persist-credentials = false;
  };
  # Installs the Nix release that the configurations and the installer for
  # `system` use, so that CI evaluates and builds with the same version.
  installNix = system: {
    uses = "cachix/install-nix-action@v31";
    "with" = {
      install_url = "https://releases.nixos.org/nix/nix-${nixVersionFor system}/install";
      # Evaluating another architecture's NixOS configuration can need built
      # Catppuccin themes through IFD, even when no system is being built.
      extra_nix_config = ''
        extra-substituters = https://catppuccin.cachix.org
        extra-trusted-public-keys = catppuccin.cachix.org-1:noG/4HkbhJb+lUAdKrph6LaozJvAeEEZj4N732IysmU=
      '';
    };
  };
  concurrency = {
    group = "\${{ github.workflow }}-\${{ github.ref }}";
    cancel-in-progress = true;
  };
  # One job for each flake attribute in `attrs`, a list or an expression that
  # gives one when the workflow runs. Each job runs `command` on its
  # attribute, so that a runner's memory holds the evaluation of only one.
  matrixJob =
    {
      runs-on,
      system,
      attrs,
      name,
      command,
    }:
    {
      inherit runs-on;
      strategy = {
        fail-fast = false;
        matrix.attr = attrs;
      };
      steps = [
        checkout
        (installNix system)
        {
          inherit name;
          env.ATTR = "\${{ matrix.attr }}";
          run = ''${command} ".#$ATTR"'';
        }
      ];
    };
  buildJob =
    args:
    matrixJob (
      args
      // {
        name = "Build";
        command = "nix build --no-update-lock-file --print-build-logs";
      }
    );
  # The jobs of `system` that `nix/ci/jobs.nix` names. The list job reads them
  # when the workflow runs, so that a new check gets a job without changes
  # here, and hands them to one job each.
  platformJobs =
    {
      platform,
      runs-on,
      system,
    }:
    let
      list = "${platform}-list";
      listed = kind: "\${{ fromJSON(needs.${list}.outputs.jobs).${kind} }}";
    in
    {
      ${list} = {
        inherit runs-on;
        outputs.jobs = "\${{ steps.list.outputs.jobs }}";
        steps = [
          checkout
          (installNix system)
          {
            id = "list";
            name = "List jobs";
            run = ''
              jobs=$(nix eval --no-update-lock-file --json .#ciJobs.${system})
              echo "jobs=$jobs" >> "$GITHUB_OUTPUT"
            '';
          }
        ];
      };
      "${platform}-build" =
        buildJob {
          inherit runs-on system;
          attrs = listed "build";
        }
        // {
          needs = [ list ];
        };
      "${platform}-evaluate" =
        matrixJob {
          inherit runs-on system;
          attrs = listed "evaluate";
          name = "Evaluate";
          command = "nix eval --no-update-lock-file --raw";
        }
        // {
          needs = [ list ];
        };
    };
  linuxJobs = platformJobs {
    platform = "linux";
    runs-on = "ubuntu-24.04-arm";
    system = linuxPlatform;
  };
  # The Darwin jobs run for the system of one Host: the first by name
  # (`attrNames` sorts them) of the Hosts whose system is Darwin. For a push
  # or a pull request, they build only its default darwin and home targets.
  darwinHostNames = lib.filter (name: (lib.systems.elaborate hosts.${name}.system).isDarwin) (
    lib.attrNames hosts
  );
  darwinHostName =
    if darwinHostNames == [ ] then
      throw "The CI's Darwin jobs run for the system of a Darwin Host, but no Host in the registry has a Darwin system."
    else
      lib.head darwinHostNames;
  darwinSystem = hosts.${darwinHostName}.system;
  darwinTarget = defaultTarget {
    target = "darwin";
    hostName = darwinHostName;
  };
  darwinHome = defaultTarget {
    target = "home";
    hostName = darwinHostName;
  };
in
{
  useJJ = true;
  defaultValues.jobs.timeout-minutes = 120;
  workflows = {
    ".github/workflows/ci.yml" = {
      name = "CI";
      inherit concurrency;
      permissions.contents = "read";
      on = {
        push.branches = [ "main" ];
        pull_request = { };
        workflow_dispatch = { };
      };
      jobs = linuxJobs // {
        darwin-build = buildJob {
          runs-on = "macos-latest";
          system = darwinSystem;
          attrs = map (name: "checks.${darwinSystem}.${lib.strings.escapeNixIdentifier name}") [
            "build-darwin-${darwinTarget}"
            "build-home-${darwinHome}"
          ];
        };
        generated-workflows = {
          runs-on = "ubuntu-24.04-arm";
          steps = [
            checkout
            (installNix linuxPlatform)
            {
              name = "Check generated workflows";
              run = ''
                nix run --no-update-lock-file .#render-workflows
                git diff --exit-code -- .github/workflows
              '';
            }
          ];
        };
      };
    };
    ".github/workflows/full-build.yml" = {
      name = "Full build";
      inherit concurrency;
      permissions.contents = "read";
      on = {
        schedule = [ { cron = "0 18 * * *"; } ];
        workflow_dispatch = { };
      };
      jobs =
        linuxJobs
        // platformJobs {
          platform = "darwin";
          runs-on = "macos-latest";
          system = darwinSystem;
        };
    };
  };
}
