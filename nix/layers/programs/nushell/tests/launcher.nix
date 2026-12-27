# Runs `u` of the configuration (`config/config.nu`) with a fake `nix` that
# fails: `u` starts the update of the repository, which must not write its lock
# file before the update itself does.
{
  layers.programs.nushell.tests.launcher =
    pkgs:
    let
      nix = pkgs.writeShellScriptBin "nix" ''
        set -eu

        state="''${LAUNCHER_STATE:?LAUNCHER_STATE is required}"
        mkdir -p "$state"
        printf '%s\n' "$@" > "$state/args"

        no_write_lock=0
        for argument in "$@"; do
          if [ "$argument" = --no-write-lock-file ]; then
            no_write_lock=1
          fi
        done
        if [ "$no_write_lock" -eq 0 ]; then
          printf '%s\n' launcher-sentinel > flake.lock
        fi

        exit 29
      '';
      sudo = pkgs.writeShellScriptBin "sudo" ''
        set -eu

        if [ "$#" -ne 1 ] || [ "$1" != -v ]; then
          printf '%s\n' 'unexpected sudo invocation' >&2
          exit 64
        fi
      '';
      # The configuration asks for the name of the system, which Nushell reads
      # here. The sandbox does not have the file.
      osRelease = pkgs.writeText "launcher-test-os-release" ''
        NAME=NixOS
      '';
    in
    pkgs.runCommandLocal "nushell-launcher"
      {
        nativeBuildInputs = [
          pkgs.nushell
          pkgs.libredirect.hook
        ];
        LAUNCHER_BIN = pkgs.symlinkJoin {
          name = "launcher-test-bin";
          paths = [
            nix
            sudo
          ];
        };
        LAUNCHER_CONFIG = ../config/config.nu;
        NIX_REDIRECTS = "/etc/os-release=${osRelease}";
      }
      ''
        bash ${./launcher.sh}
        touch "$out"
      '';
}
