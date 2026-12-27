# The workflows of the CI, as actions.nix takes them: `ci.yml` runs on a push and
# a pull request, and `full-build.yml` every day. They are made for
# `configurations`, as the mechanism has them (`nix/loader/assembly.nix`), and for
# `nixVersionFor`, which gives the version of Nix that a platform has.
{ lib }:
{
  layers.tools.ci.values.workflows =
    { configurations, nixVersionFor }:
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
      # The jobs that the output `ciJobs` names for `system` (`jobs.nix`). The list
      # job reads them when the workflow runs, so that a new check gets a job
      # without changes here, and hands them to one job each.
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
      # The configurations of each class that a person means who names only their
      # Host, by name.
      defaults = lib.mapAttrs (
        _: ones: lib.filter (one: lib.all lib.id (lib.attrValues one.default)) (lib.attrValues ones)
      ) configurations;
      # The Darwin jobs run for the platform of the first of them that is a system
      # of nix-darwin. For a push or a pull request, they build only it and the
      # default Home of its Host.
      darwin =
        if defaults.darwin == [ ] then
          throw "The Darwin jobs of the CI run for a system of nix-darwin that is the default one of its Host, but there is none."
        else
          lib.head defaults.darwin;
      darwinHomes = lib.filter (home: home.identity.host == darwin.identity.host) defaults.home;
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
              inherit (darwin) system;
              attrs = map (one: "checks.${one.system}.${lib.strings.escapeNixIdentifier one.check}") (
                [ darwin ] ++ darwinHomes
              );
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
              inherit (darwin) system;
            };
        };
      };
    };
}
