# Darwin の job が build する構成（`values/workflows.nix`）。workflow の中身は、
# 生成した `.github/workflows` の差分で見る。
{ lib, config }:
let
  # 偽の構成 `configurations` から作った、`ci.yml` の Darwin の job。偽の Nix の
  # version は、platform の名前。
  darwinBuild =
    configurations:
    (config.layers.tools.ci.values.workflows {
      inherit configurations;
      nixVersionFor = lib.id;
    }).workflows.".github/workflows/ci.yml".jobs.darwin-build;

  # `system` で動く偽の Host の、`class` の構成。仕組みが道具に渡すのと同じく
  # 名前で引き、workflow が読むものだけを持つ。それぞれの名前について、
  # Host の既定でない値を挙げる。
  ofHost =
    class: host: system:
    lib.mapAttrs (
      name: changed: {
        identity = { inherit host; };
        inherit system;
        default = {
          theme = true;
        }
        // lib.genAttrs changed (_: false);
        check = "build-${class}-${name}";
      }
    );
  job = darwinBuild {
    darwin =
      ofHost "darwin" "mac-a" "x86_64-darwin" {
        mac-a-dark = [ "theme" ];
        mac-a-lab = [ "deployment" ];
        mac-a-light = [ ];
      }
      // ofHost "darwin" "mac-b" "aarch64-darwin" { mac-b-light = [ ]; };
    home =
      ofHost "home" "mac-a" "x86_64-darwin" {
        mac-a-guest = [ "account" ];
        mac-a-me = [ ];
      }
      // ofHost "home" "mac-b" "aarch64-darwin" { mac-b-me = [ ]; };
  };
in
{
  layers.tools.ci.tests.workflows =
    # どの値も既定の nix-darwin の構成のうち、名前の順で最初のものと、その Host の
    # 既定の Home を、その platform の Nix で build する。
    assert
      job.strategy.matrix.attr == [
        "checks.x86_64-darwin.build-darwin-mac-a-light"
        "checks.x86_64-darwin.build-home-mac-a-me"
      ];
    assert lib.any (
      step: step."with".install_url or null == "https://releases.nixos.org/nix/nix-x86_64-darwin/install"
    ) job.steps;
    # そういう構成がなければ、job の評価が止まる。
    assert
      !(builtins.tryEval (
        lib.deepSeq (darwinBuild {
          darwin = ofHost "darwin" "mac" "aarch64-darwin" { mac-lab = [ "deployment" ]; };
          home = { };
        }) true
      )).success;
    pkgs: pkgs.runCommandLocal "ci-workflows-test" { } ''touch "$out"'';
}
