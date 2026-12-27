# 機器の報告がある NixOS の構成は、どの platform のものも、すべて installer で
# 入れられること。`installerMetadata` を評価する出力は、ほかにない。
# installer が評価するのは、機器の上でのこと。
{ config }:
{
  layers.tools.installer.tests.configurations =
    pkgs:
    pkgs.writeText "installer-metadata.json" (
      builtins.toJSON config.layers.tools.installer.outputs.installerMetadata
    );
}
