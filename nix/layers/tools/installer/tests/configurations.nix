# The installer can install every NixOS configuration that has a report of its
# machine, of each platform. No other output evaluates `installerMetadata`, and
# the installer does it on the machine.
{ config }:
{
  layers.tools.installer.tests.configurations =
    pkgs:
    pkgs.writeText "installer-metadata.json" (
      builtins.toJSON config.layers.tools.installer.outputs.installerMetadata
    );
}
