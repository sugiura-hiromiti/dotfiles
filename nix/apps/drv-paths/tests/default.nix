{
  lib,
  pkgs,
}:
let
  fakeNixEvalJobs = pkgs.writeShellApplication {
    name = "fake-nix-eval-jobs";
    text = builtins.readFile ./fake-nix-eval-jobs.sh;
  };
  app = import ../. {
    inherit lib pkgs;
    source = "/fake/source";
    configurationNames = {
      home = [ "h" ];
      nixos = [ "n" ];
      darwin = [ "d" ];
    };
    nixEvalJobs = lib.getExe fakeNixEvalJobs;
  };
in
{
  drv-paths-listing =
    pkgs.runCommandLocal "drv-paths-listing-check"
      {
        DRV_PATHS_APP = app.program;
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
          '<--expr><import /fake/source/nix/apps/drv-paths/configurations.nix { source = "/fake/source"; }>'; do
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
