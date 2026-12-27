# How the mechanism reads a file (nix/loader/default.nix 4.1 and 4.3): which
# arguments the file gets, and what it may return.
{ lib }:
let
  quote = names: lib.concatMapStringsSep ", " (name: "`${name}`") names;

  # The names of the arguments that `value`, what a file holds, asks for, as
  # `lib.functionArgs` gives them.
  asked = value: if lib.isFunction value then lib.functionArgs value else { };
in
{
  inherit asked quote;

  # `value` applied to the arguments that it names, out of `available`. A file
  # gets only the arguments that it names; naming another one stops it, even
  # with a default (4.3).
  call =
    file: available: value:
    if lib.isFunction value then
      let
        refused = lib.attrNames (removeAttrs (asked value) (lib.attrNames available));
      in
      if refused != [ ] then
        throw "${file} asks for ${quote refused}, which it does not get. It gets ${quote (lib.attrNames available)} (nix/loader/default.nix 4.3)."
      else
        value (builtins.intersectAttrs (asked value) available)
    else
      value;

  # The value at `path` in `value`, which holds nothing else: a file writes
  # only the option that its path names (4.1).
  returns =
    file: path: value:
    let
      step =
        state: key:
        let
          names = if lib.isAttrs state.value then lib.attrNames state.value else [ ];
          other = lib.remove key names;
        in
        if other != [ ] || !(state.value ? ${key}) then
          throw "${file} writes ${
            if other == [ ] then
              "nothing"
            else
              quote (map (name: lib.showOption (state.done ++ [ name ])) other)
          }, but a file writes only the option that its path names: `${lib.showOption path}` (nix/loader/default.nix 4.1)."
        else
          {
            done = state.done ++ [ key ];
            value = state.value.${key};
          };
    in
    (lib.foldl' step {
      done = [ ];
      inherit value;
    } path).value;
}
