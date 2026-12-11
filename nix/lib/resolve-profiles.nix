# Resolves the Host files of a configuration: the Host's `common.nix`, then
# its `<target>.nix`, the ones that exist. Each is wrapped so that it writes
# only `dotfiles` (`host-file.nix`).
{ lib }:
{
  target,
  host,
}:
let
  hostFile = import ./host-file.nix { inherit lib; };
  dir = ../profiles/hosts + "/${host}";
in
assert lib.assertMsg (builtins.pathExists dir)
  "Unknown Host '${host}': ${toString dir} does not exist.";
map (path: hostFile path (import path)) (
  lib.filter builtins.pathExists [
    (dir + "/common.nix")
    (dir + "/${target}.nix")
  ]
)
