{
  lib,
  self,
  hosts,
  hostNames,
  mkTargetConfigEntries,
}:
{
  perSystem =
    {
      config,
      pkgs,
      system,
      ...
    }:
    {
      apps = {
        build-installer = import ../apps/build-installer {
          inherit lib pkgs;
        };
        drv-paths = import ../apps/drv-paths {
          inherit lib pkgs;
          source = self.outPath;
          configurationNames = lib.mapAttrs (_: kind: lib.attrNames (self.${kind.flakeOutput} or { })) (
            import ../lib/configuration-outputs.nix
          );
        };
        update = import ../apps/update {
          inherit
            lib
            pkgs
            system
            hosts
            hostNames
            mkTargetConfigEntries
            ;
          source = self.outPath;
        };
        fix = import ../apps/fix {
          inherit lib pkgs;
          formatter = config.treefmt.build.wrapper;
        };
      };
    };
}
