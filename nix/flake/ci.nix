{
  lib,
  hosts,
  defaultTarget,
  readyNixosTargetEntries,
  actions-nix,
  nixpkgs,
}:
let
  ciConfig = import ../ci {
    inherit
      hosts
      lib
      defaultTarget
      readyNixosTargetEntries
      ;
    # The configurations and the installer use nixpkgs' `nix`.
    nixVersionFor = system: nixpkgs.legacyPackages.${system}.nix.version;
  };
in
{
  perSystem =
    { pkgs, ... }:
    let
      actionsEval = actions-nix.lib.evalModule pkgs ciConfig;
    in
    {
      packages.render-workflows = actionsEval.config.build.renderWorkflows;
    };
}
