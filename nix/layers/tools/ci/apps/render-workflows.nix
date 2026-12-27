# `nix run .#render-workflows` は、workflow を `.github/workflows/` に書く。
# CI もこれを動かし、そこにある workflow が flake のものと同じかを確かめる。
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
        # 構成と installer は、nixpkgs の Nix を使う。nixpkgs は、patch を
        # 当てた Nix の version に、`+` と patch の数を付ける（`2.35.6+1`）。
        # Nix を入れる script があるのは、その元の release。
        nixVersionFor = system: lib.head (lib.splitString "+" nixpkgs.legacyPackages.${system}.nix.version);
      };
    in
    {
      type = "app";
      meta.description = "Write the workflows of the CI to .github/workflows";
      program = lib.getExe (actions-nix.lib.evalModule pkgs workflows).config.build.renderWorkflows;
    };
}
