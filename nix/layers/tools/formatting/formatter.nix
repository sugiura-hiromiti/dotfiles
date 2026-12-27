# `nix fmt` runs treefmt.
{ config }:
{
  layers.tools.formatting.formatter =
    pkgs: (config.layers.tools.formatting.values.treefmt pkgs).wrapper;
}
