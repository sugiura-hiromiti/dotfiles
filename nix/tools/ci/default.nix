# CI。job と workflow を、flake の出力と構成から作る。
{
  lib,
  config,
  self,
  nixpkgs,
  actions-nix,
  ...
}:
let
  workflows = import ./workflows.nix {
    inherit lib;
    inherit (config) configurations;
    # 構成と installer は、nixpkgs の Nix を使う。nixpkgs は、patch を当てた
    # Nix の version に、`+` と patch の数を付ける（`2.35.6+1`）。Nix を入れる
    # script があるのは、その元の release。
    nixVersionFor = system: lib.head (lib.splitString "+" nixpkgs.legacyPackages.${system}.nix.version);
  };
in
{
  # flake の platform ごとの job。workflow は、これを実行のときに読む。
  # だから、新しい check には、workflow を変えなくても job ができる。
  flake.ciJobs = lib.genAttrs (lib.attrNames self.checks) (
    system:
    import ./jobs.nix {
      inherit lib system;
      outputs = self;
    }
  );
  perSystem =
    { config, pkgs, ... }:
    {
      # `nix run .#render-workflows` は、workflow を `.github/workflows/` に
      # 書く。CI もこれを動かし、そこにある workflow が flake のものと同じかを
      # 確かめる。
      apps.render-workflows = {
        meta.description = "CI の workflow を .github/workflows に書く";
        program = (actions-nix.lib.evalModule pkgs workflows).config.build.renderWorkflows;
      };
      checks = {
        # VM の要らない check のすべてで、CI が使う。VM のテストの名前は、`-vm` で
        # 終える。
        non-vm = pkgs.linkFarm "non-vm-checks" (
          lib.filterAttrs (name: _: name != "non-vm" && !lib.hasSuffix "-vm" name) config.checks
        );
      }
      // lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
        ci-jobs = import ./tests/jobs.nix { inherit lib pkgs; };
        ci-workflows = import ./tests/workflows.nix { inherit lib pkgs; };
      };
    };
}
