# 項目を持ち寄る表。複数の module が名前付きの項目を足し、1 つの読み手が使う
# option のためのもの。読み手が宣言する。
{ lib, ... }:
rec {
  # 項目が `options` の欄を持つ表の、型。Host は、ほかを残したまま、
  # 1 つの項目だけを `enable = false` で止められる。
  tableOf =
    options:
    lib.types.attrsOf (
      lib.types.submodule {
        options = {
          enable = lib.mkOption {
            type = lib.types.bool;
            default = true;
            description = "この項目を使うかどうか。";
          };
        }
        // options;
      }
    );

  # 項目が実行する command の欄。
  command = lib.mkOption {
    # 2 か所に書いた list が、黙ってつながらないようにする。
    type = lib.types.uniq (lib.types.nonEmptyListOf lib.types.str);
    description = "program とその引数。shell を通さずに実行する。";
  };

  # 読み手が使う項目。
  enabled = lib.filterAttrs (_: item: item.enable);

  # 読み手が、`field` の同じ値を 1 度しか受け取らない表の、重なりの報告。
  # `path` は、その表の option。
  uniqueField =
    {
      path,
      field,
      table,
    }:
    let
      items = enabled table;
      duplicates = lib.filterAttrs (_: names: lib.length names > 1) (
        lib.groupBy (name: items.${name}.${field}) (lib.attrNames items)
      );
    in
    {
      assertion = duplicates == { };
      message = "${path} の 2 つ以上の項目が、同じ ${field} を持つ（${
        lib.concatStringsSep "; " (
          lib.mapAttrsToList (value: names: "${value}: ${lib.concatStringsSep ", " names}") duplicates
        )
      }）。1 つだけを残して enable = false にするか、${field} を変える。";
    };
}
