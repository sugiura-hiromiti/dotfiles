# 項目を持ち寄る表。複数の module が名前付きの項目を足し、1 つの読み手が使う
# option で、base の層が宣言する。
{ lib, ... }:
{
  library.tables = rec {
    # 項目が `options` の欄を持つ表の、型。項目はそれぞれ独立しているので、
    # Host は、ほかを残したまま、1 つの項目だけを `enable = false` で
    # 止められる。
    tableOf =
      options:
      lib.types.attrsOf (
        lib.types.submodule {
          options = {
            enable = lib.mkOption {
              type = lib.types.bool;
              default = true;
              description = "Whether the reader of the table uses this item.";
            };
          }
          // options;
        }
      );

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
        message = "${path} has the same ${field} in more than one item (${
          lib.concatStringsSep "; " (
            lib.mapAttrsToList (value: names: "${value}: ${lib.concatStringsSep ", " names}") duplicates
          )
        }); set enable = false on all but one of them, or change the ${field}.";
      };
  };
}
