# Runs the root device selection of impermanence with a fake blkid.
{ pkgs }:
pkgs.runCommandLocal "root-device-test"
  {
    nativeBuildInputs = [
      pkgs.python3
      pkgs.bash
    ];
  }
  ''
    python3 ${./root-device.py} ${../../modules/nixos/base/impermanence/root-device.sh}
    touch "$out"
  ''
