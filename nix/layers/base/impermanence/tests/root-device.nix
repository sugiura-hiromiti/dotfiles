# Runs the selection of the root device (`../root-device.sh`) with a fake
# blkid.
{
  layers.base.impermanence.tests.root-device =
    pkgs:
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
