# The module of flake-parts that makes the outputs of the flake of those that
# the mechanism collects (`outputs.nix`). It is beside the rest of the
# mechanism, which evaluates without flake-parts too, such as in its tests.
{ config, ... }:
{
  perSystem =
    { pkgs, ... }:
    {
      apps = config.outputs.apps pkgs;
      checks = config.outputs.checks pkgs;
      devShells = config.outputs.devShells pkgs;
      formatter = config.outputs.formatter pkgs;
    };
  inherit (config.outputs) flake;
}
