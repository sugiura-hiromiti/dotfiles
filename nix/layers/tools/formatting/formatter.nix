# `nix fmt` は、treefmt を動かす。
{ config }:
{
  layers.tools.formatting.formatter =
    pkgs: (config.layers.tools.formatting.values.treefmt pkgs).wrapper;
}
