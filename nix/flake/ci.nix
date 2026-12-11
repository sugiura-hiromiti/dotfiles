{
  lib,
  self,
  hosts,
  defaultTarget,
  actions-nix,
  nixpkgs,
}:
let
  ciConfig = import ../ci {
    inherit
      hosts
      lib
      defaultTarget
      ;
    # The configurations and the installer use nixpkgs' `nix`.
    nixVersionFor = system: nixpkgs.legacyPackages.${system}.nix.version;
  };
in
{ config, ... }:
{
  # The jobs that the workflows run for each system, which they read when
  # they run.
  flake.ciJobs = lib.genAttrs config.systems (
    system:
    import ../ci/jobs.nix {
      inherit lib system;
      outputs = self;
    }
  );
  perSystem =
    { pkgs, ... }:
    let
      actionsEval = actions-nix.lib.evalModule pkgs ciConfig;
    in
    {
      packages.render-workflows = actionsEval.config.build.renderWorkflows;
    };
}
