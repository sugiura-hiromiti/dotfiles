# The script of the app, against a fake nix-eval-jobs: what it asks for, and
# that it lists either every configuration or none.
{ lib, config }:
let
  # One configuration of each class, as the mechanism has it, and a NixOS
  # system that is not ready.
  configurations = {
    home.h = {
      ready = true;
      attrPath = [
        "homeConfigurations"
        "h"
        "activationPackage"
      ];
    };
    nixos = lib.genAttrs [ "n" "pending" ] (name: {
      ready = name == "n";
      attrPath = [
        "nixosConfigurations"
        name
        "config"
        "toplevel"
      ];
    });
    darwin.d = {
      ready = true;
      attrPath = [
        "darwinConfigurations"
        "d"
        "system"
      ];
    };
  };
in
{
  layers.tools.drv-paths.checks.drv-paths-listing =
    pkgs:
    pkgs.runCommandLocal "drv-paths-listing-check"
      {
        DRV_PATHS_APP = lib.getExe (
          config.layers.tools.drv-paths.values.script pkgs {
            inherit configurations;
            source = "/fake/source";
            nixEvalJobs = lib.getExe (
              pkgs.writeShellApplication {
                name = "fake-nix-eval-jobs";
                text = builtins.readFile ./fake-nix-eval-jobs.sh;
              }
            );
          }
        );
      }
      ''
        state=$(mktemp -d)
        export DRV_PATHS_TEST_STATE="$state"

        run_case() {
          DRV_PATHS_TEST_CASE="$1" "$DRV_PATHS_APP" >"$state/stdout" 2>"$state/stderr"
        }

        expect_text() {
          if ! grep -qF -- "$1" "$2"; then
            printf 'expected %s in %s:\n' "$1" "$2" >&2
            cat "$2" >&2
            exit 1
          fi
        }

        # A complete evaluation lists every configuration, sorted by name.
        if ! run_case complete; then
          cat "$state/stderr" >&2
          exit 1
        fi
        printf '%s\n' \
          'darwin/d /nix/store/d.drv' \
          'home/h /nix/store/h.drv' \
          'nixos/n /nix/store/n.drv' |
          diff -u - "$state/stdout"
        for argument in \
          '<--impure>' \
          '<--force-recurse>' \
          '<--workers><1>' \
          '<--max-memory-size><' \
          '<--expr><let flake = builtins.getFlake "path:/fake/source"; in { darwin.d = flake.darwinConfigurations.d.system; home.h = flake.homeConfigurations.h.activationPackage; nixos.n = flake.nixosConfigurations.n.config.toplevel; }>'; do
          expect_text "$argument" "$state/arguments"
        done

        # Any other result fails, names the configuration, and lists nothing.
        expect_failure() {
          if run_case "$1"; then
            printf 'drv-paths succeeded in the %s case\n' "$1" >&2
            exit 1
          fi
          if [ -s "$state/stdout" ]; then
            printf 'drv-paths listed configurations in the %s case\n' "$1" >&2
            exit 1
          fi
          shift
          for text in "$@"; do
            expect_text "$text" "$state/stderr"
          done
        }
        expect_failure error 'nixos/n' 'fake evaluation failure'
        expect_failure missing 'darwin/d'
        expect_failure unexpected 'home/x'
        expect_failure crashed 'nix-eval-jobs'

        touch "$out"
      '';
}
