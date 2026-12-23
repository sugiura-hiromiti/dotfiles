# The rule that a module of a unit keeps in a configuration
# (docs/flake-modules.md 4.1): it declares options only in the entry of its
# unit, `dotfiles.<layer>.<name>`. `layers.nix` puts it on each module that a
# file of a unit gives a class; a module of an exception keeps none (4.4).
#
# It reads the `options` of the module that the file gives, in each form of a
# module: a function, an attribute set, or a path, which it imports at the key
# and the location that the module system would give it. It does not read the
# modules in `imports`: an upstream module, which a unit imports, declares the
# upstream options, and is not told apart from a module that the file writes
# there.
{ lib }:
let
  inherit (import ./file.nix { inherit lib; }) quote;

  # The paths of the options that `options`, the declarations of a module,
  # declares, below `path`.
  declared =
    path: options:
    if lib.isOption options then
      [ path ]
    else
      lib.concatLists (lib.mapAttrsToList (name: declared (path ++ [ name ])) options);
in
# The module `module`, which the file `file` gives a class of the unit `name`
# of `layer`, with the rule.
{
  file,
  layer,
  name,
}:
let
  entry = [
    "dotfiles"
    layer
    name
  ];
  # `module`, an attribute set, which stops when it declares an option outside
  # the entry.
  keep =
    module:
    let
      outside = lib.filter (path: !lib.lists.hasPrefix entry path) (declared [ ] (module.options or { }));
    in
    lib.throwIf (outside != [ ])
      "${file} declares ${quote (map lib.showOption outside)}, but a module of a unit declares options only in the entry of its unit, `${lib.showOption entry}`. An upstream module, which declares its own, goes in `imports` (docs/flake-modules.md 4.1)."
      module;
  restrict =
    module:
    if lib.isFunction module then
      lib.mirrorFunctionArgs module (arguments: keep (module arguments))
    else if lib.isAttrs module then
      keep module
    else
      {
        _file = toString module;
        key = toString module;
        imports = [ (restrict (import module)) ];
      };
in
restrict
