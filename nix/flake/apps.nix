{ lib }:
{
  perSystem =
    { pkgs, ... }:
    {
      apps = {
        build-installer = import ../apps/build-installer {
          inherit lib pkgs;
        };
      };
    };
}
