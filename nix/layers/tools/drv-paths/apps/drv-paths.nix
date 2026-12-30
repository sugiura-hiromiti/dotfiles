# `nix run .#drv-paths` は、この app の元になった source の、すべての構成の
# drvPath を並べる。
{
  lib,
  config,
  source,
}:
{
  layers.tools.drv-paths.apps.drv-paths = pkgs: {
    type = "app";
    meta.description = "すべての構成の drvPath を並べる";
    program = lib.getExe (
      config.layers.tools.drv-paths.values.script pkgs {
        inherit source;
        inherit (config) configurations;
      }
    );
  };
}
