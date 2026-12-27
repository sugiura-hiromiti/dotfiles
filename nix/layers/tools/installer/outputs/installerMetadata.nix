# What the installer reads of each NixOS configuration that it can install
# (`values/metadata.nix`), by name. The installer evaluates it on the machine,
# from the source that has the report of that machine.
{
  lib,
  config,
  source,
}:
{
  layers.tools.installer.outputs.installerMetadata = lib.mapAttrs (
    _: one:
    config.layers.tools.installer.values.metadata {
      inherit (one) configuration;
      report = "${source}/${one.report}";
    }
  ) (lib.filterAttrs (_: one: one.ready) config.configurations.nixos);
}
