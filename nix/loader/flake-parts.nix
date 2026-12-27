# 仕組みが集めた出力（`outputs.nix`）を flake の出力にする、flake-parts の
# module。仕組みのほかの部分は、テストの中のように、flake-parts がなくても
# 評価できる。だから、これだけを別の file に分けてある。
{ config, ... }:
{
  perSystem =
    { pkgs, ... }:
    {
      apps = config.outputs.apps pkgs;
      checks = config.outputs.checks pkgs;
      devShells = config.outputs.devShells pkgs;
      formatter = config.outputs.formatter pkgs;
    };
  inherit (config.outputs) flake;
}
