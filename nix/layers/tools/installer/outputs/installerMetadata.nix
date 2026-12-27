# installer が、入れることのできる NixOS の構成のそれぞれについて読むもの
# （`values/metadata.nix`）。構成の名前で引く。installer は、
# これを機器の上で、その機器の報告を加えた source から評価する。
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
