# Wraps a Host file so that it writes only `dotfiles`. Any other top-level key,
# `imports`, `config` and `options` included, stops the evaluation and names
# the file and the key, so a Host file is written in the shorthand form.
#
# The top-level `mkIf`, `mkMerge`, `mkOverride` and `mkOrder` are looked
# through without evaluating their conditions, so a key under `mkIf false`
# stops too. The wrapped module keeps the Host file as the location of its
# definitions and adds no `imports` level, because a deeper import changes the
# order of list definitions.
{ lib }:
file: module:
let
  # The attribute sets that the top-level properties hold.
  sets =
    value:
    if value._type or null == "merge" then
      lib.concatMap sets value.contents
    else if
      lib.elem (value._type or null) [
        "if"
        "override"
        "order"
      ]
    then
      sets value.content
    else
      [ value ];
  check =
    value:
    let
      outside = lib.unique (
        lib.filter (key: key != "dotfiles") (lib.concatMap lib.attrNames (sets value))
      );
    in
    if outside == [ ] then
      value
    else
      throw "Host file '${toString file}' writes outside dotfiles: ${lib.concatStringsSep ", " outside}. A Host file writes only dotfiles.";
  checked = value: {
    _file = file;
    config = check value;
  };
in
if lib.isFunction module then
  lib.setFunctionArgs (args: checked (module args)) (lib.functionArgs module)
else
  checked module
