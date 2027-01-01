# root の device の選択（`../root-device.sh`）を、偽の blkid で動かす。
{ pkgs, ... }:
{
  checks.impermanence-root-device =
    pkgs.runCommandLocal "root-device-test"
      {
        nativeBuildInputs = [
          pkgs.python3
          pkgs.bash
        ];
      }
      ''
        python3 ${./root-device.py} ${../root-device.sh}
        touch "$out"
      '';
}
