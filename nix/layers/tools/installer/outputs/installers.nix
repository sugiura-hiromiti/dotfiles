# NixOS の構成のそれぞれを入れる ISO。platform と、構成の名前で引く。
# まだ評価できない構成のものもあり、足りない報告は、その installer が作る。
# `packages` ではなく、別の出力にしてある。`nix develop` と `nix run` は
# `packages` の名前を読むので、Host に誤りがあると、どちらも止まってしまう
# （`nix/loader/default.nix` の 4.3）。
{
  lib,
  config,
  source,
}:
let
  iso =
    one:
    (config.layers.tools.installer.values.iso {
      inherit source;
      inherit (one) system;
      inherit (one.identity) host;
      target = one.identity.name;
      primaryAccount = one.identity.account;
      facterRelativePath = one.report;
    }).config.system.build.isoImage;
in
{
  layers.tools.installer.outputs.installers = lib.mapAttrs (
    _: ones: lib.listToAttrs (map (one: lib.nameValuePair one.identity.name (iso one)) ones)
  ) (lib.groupBy (one: one.system) (lib.attrValues config.configurations.nixos));
}
