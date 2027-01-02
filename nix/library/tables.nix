# 項目を持ち寄る表。複数の module が名前付きの項目を足し、1 つの読み手が使う
# option のためのもの。読み手が宣言する。
{ lib, ... }:
{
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
}
