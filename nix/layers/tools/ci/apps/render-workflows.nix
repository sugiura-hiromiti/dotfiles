# `nix run .#render-workflows` writes the workflows to `.github/workflows/`. The
# CI runs it too, to see that they are those of the flake.
{
  lib,
  config,
  nixpkgs,
  actions-nix,
}:
{
  layers.tools.ci.apps.render-workflows =
    pkgs:
    let
      workflows = config.layers.tools.ci.values.workflows {
        inherit (config) configurations;
        # The configurations and the installer use the Nix of nixpkgs.
        nixVersionFor = system: nixpkgs.legacyPackages.${system}.nix.version;
      };
    in
    {
      type = "app";
      meta.description = "Write the workflows of the CI to .github/workflows";
      program = lib.getExe (actions-nix.lib.evalModule pkgs workflows).config.build.renderWorkflows;
    };
}
