# `nix run .#drv-paths` lists the drvPath of every configuration of the source
# that the app was built from.
{
  lib,
  config,
  source,
}:
{
  layers.tools.drv-paths.apps.drv-paths = pkgs: {
    type = "app";
    meta.description = "List the drvPath of every configuration";
    program = lib.getExe (
      config.layers.tools.drv-paths.values.script pkgs {
        inherit source;
        inherit (config) configurations;
      }
    );
  };
}
