# `nix run .#drv-paths` は、この app の元になった source の、すべての構成の
# drvPath を並べる。
{
  lib,
  config,
  self,
  ...
}:
let
  inherit (config) configurations;
in
{
  perSystem =
    { pkgs, ... }:
    {
      apps.drv-paths = {
        meta.description = "すべての構成の drvPath を並べる";
        program = import ./script.nix {
          inherit lib pkgs configurations;
          source = self.outPath;
        };
      };
      checks.drv-paths-listing = import ./tests/listing.nix { inherit lib pkgs; };
    };
}
