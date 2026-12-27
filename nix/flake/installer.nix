# The installer of each NixOS configuration that a Host declares, and what it
# reads of the configuration, from the list of the mechanism
# (`nix/loader/assembly.nix`).
{
  lib,
  nixpkgs,
  self,
}:
{ config, ... }:
let
  inherit (config.configurations) nixos;
  metadata = import ../installer/metadata.nix { inherit lib; };
in
{
  flake = {
    # What the installer reads of each configuration that it can install. The
    # check `installer-metadata` evaluates all of it.
    installerMetadata = lib.mapAttrs (
      _: one:
      metadata {
        inherit (one) configuration;
        report = self + "/${one.report}";
      }
    ) (lib.filterAttrs (_: one: one.ready) nixos);

    # The ISOs, by platform and by the name of the configuration, also of one
    # that is not ready: its installer makes the report that it lacks. They are
    # an output of their own, because `nix develop` and `nix run` read the names
    # of the `packages`, and an error in a Host would stop them
    # (docs/flake-modules.md 4.3).
    installers = lib.mapAttrs (
      system: ones:
      lib.listToAttrs (
        map (
          one:
          lib.nameValuePair one.identity.name
            (import ../installer/iso.nix {
              inherit nixpkgs system;
              source = self.outPath;
              inherit (one.identity) host;
              target = one.identity.name;
              primaryAccount = one.identity.account;
              facterRelativePath = one.report;
            }).config.system.build.isoImage
        ) ones
      )
    ) (lib.groupBy (one: one.system) (lib.attrValues nixos));
  };
}
