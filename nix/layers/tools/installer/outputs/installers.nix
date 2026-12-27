# The ISO that installs each NixOS configuration, by platform and by the name
# of the configuration, also of one that is not ready: its installer makes the
# report that it lacks. They are an output of their own, because `nix develop`
# and `nix run` read the names of the `packages`, and an error in a Host would
# stop them (nix/loader/default.nix 4.3).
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
