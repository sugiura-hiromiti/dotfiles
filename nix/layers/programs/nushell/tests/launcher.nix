# このリポジトリの update を起動する、`config/config.nu` の `u` を、失敗する
# 偽の `nix` で動かす。update が自分で書くより前に、その起動が lock file を
# 書いてはならない。
{
  layers.programs.nushell.tests.launcher =
    pkgs:
    let
      nix = pkgs.writeShellScriptBin "nix" ''
        set -eu

        state="''${LAUNCHER_STATE:?LAUNCHER_STATE が要る}"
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
          printf '%s\n' 'sudo の引数が違う' >&2
          exit 64
        fi
      '';
      # 設定が尋ねる system の名前を、Nushell は /etc/os-release から読む。
      # sandbox には、その file がない。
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
