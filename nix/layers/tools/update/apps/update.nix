# `nix run .#update` updates the inputs of the flake that it is built from, and
# switches the machine to the configurations that come out.
{
  lib,
  config,
  source,
}:
{
  layers.tools.update.apps.update =
    pkgs:
    let
      inherit (config.layers.tools.update.values) plan script;
      data = plan {
        inherit (pkgs.stdenv.hostPlatform) system;
        inherit (config) configurations;
        networkNames = lib.mapAttrs (host: { values, ... }: values.hostName or host) config.layers.hosts;
      };
    in
    {
      type = "app";
      meta.description = "Update flake inputs and switch the current host configuration";
      program = toString (
        script pkgs {
          inherit source;
          planFile = pkgs.writeText "dotfiles-update-plan.json" (builtins.toJSON data);
        }
      );
    };
}
