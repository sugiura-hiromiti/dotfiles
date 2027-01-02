# `nix run .#update` は、この app の元になった flake の input を更新し、
# そこからできる構成に、機器を切り替える。theme は、時刻で選ぶ。上流の nh にも
# 同じ働き（`--update`）があるが、時刻では選べないので、使わない。
{
  lib,
  config,
  self,
  ...
}:
let
  inherit (config) configurations layers;
  networkNames = lib.mapAttrs (_: { interface, ... }: interface.hostName) layers.hosts;
in
{
  perSystem =
    { pkgs, system, ... }:
    let
      plan = import ./plan.nix {
        inherit
          lib
          system
          configurations
          networkNames
          ;
      };
    in
    {
      apps.update = {
        meta.description = "flake の input を更新し、この機器の構成を切り替える";
        program = toString (
          import ./script.nix {
            inherit lib pkgs;
            source = self.outPath;
            planFile = pkgs.writeText "dotfiles-update-plan.json" (builtins.toJSON plan);
            identityPath = "/etc/${layers.programs.update.values.identityPath}";
          }
        );
      };
      checks = {
        update-operation-consistency = import ./tests/operation-consistency.nix { inherit lib pkgs; };
      }
      // lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
        update-plan = import ./tests/plan.nix { inherit lib pkgs; };
      };
    };
}
