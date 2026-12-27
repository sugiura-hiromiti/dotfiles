# 仕組みが file をどう読むか（`default.nix` の 4.1・4.3）。file がどの引数を
# 受け取り、何を返してよいか。
{ lib }:
let
  quote = names: lib.concatMapStringsSep ", " (name: "`${name}`") names;

  # `value`（file の中身）が求める引数の名前。`lib.functionArgs` が返す
  # 形のまま。
  asked = value: if lib.isFunction value then lib.functionArgs value else { };
in
{
  inherit asked quote;

  # `value` に、それが名前で挙げた引数を、`available` から渡した結果。
  # file が受け取るのは、名前で挙げた引数だけ。`available` にないものを
  # 挙げると、既定値があっても止まる（4.3）。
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

  # `value` の中の、`path` にある値。`value` は、ほかに何も持てない。
  # file が書けるのは、自分の path が指す option だけ（4.1）。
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
