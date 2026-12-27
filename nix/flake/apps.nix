{
  lib,
  self,
  hosts,
  hostNames,
  mkTargetConfigEntries,
}:
{
  perSystem =
    { pkgs, system, ... }:
    {
      apps = {
        build-installer = import ../apps/build-installer {
          inherit lib pkgs;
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
      };
    };
}
