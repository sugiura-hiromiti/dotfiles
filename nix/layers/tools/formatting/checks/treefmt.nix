# Every file of the repository is formatted.
{ config, source }:
let
  # The source without `.git`. The check of treefmt-nix commits the source in
  # a new git repository, runs treefmt, and finds its changes with
  # `git diff`. A `path:` flake copies `.git` too, so the check reuses that
  # repository, and when the working copy has no changes, the commit finds
  # nothing to record and fails.
  projectRoot = builtins.path {
    name = "source";
    path = source;
    filter = path: _type: baseNameOf path != ".git";
  };
in
{
  layers.tools.formatting.checks.treefmt =
    pkgs: (config.layers.tools.formatting.values.treefmt pkgs).check projectRoot;
}
