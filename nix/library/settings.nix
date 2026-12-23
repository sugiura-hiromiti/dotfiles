# Settings of a Program that a Host can change one by one. The Program declares
# `settings` with the attribute set form of the upstream type, writes its own
# values through `defaults`, and passes `settings` to the upstream option. A
# Host that writes the same key replaces that value, and a list as a whole.
{ lib, ... }:
{
  library.settings = {
    # Gives each value that is not an attribute set the priority of mkDefault.
    # A derivation counts as a value.
    defaults = lib.mapAttrsRecursiveCond (value: !lib.isDerivation value) (_: lib.mkDefault);
  };
}
