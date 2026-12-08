# A Program with the interface only. Tests load it in place of a Program that a
# Feature requests but that the test does not need.
{ lib }:
name:
{ config, ... }:
(import ../../lib/constructors.nix { inherit lib; }).mkProgram {
  inherit config name;
  description = "the stand-in for ${name}";
}
