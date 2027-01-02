# 項目を持ち寄る表（`library.tables`）のテスト。偽の表に、Program の役の module が
# 項目を足し、Host の役の module が 1 つを止める。
{
  lib,
  library,
  pkgs,
  ...
}:
let
  inherit (library) tables;

  table =
    (lib.evalModules {
      modules = [
        { options.table = lib.mkOption { type = tables.tableOf { }; }; }
        {
          table = {
            launcher = { };
            terminal = { };
          };
        }
        { table.launcher.enable = false; }
      ];
    }).config.table;
  used = lib.attrNames (tables.enabled table);
in
{
  checks.niri-tables =
    assert lib.assertMsg (
      used == [ "terminal" ]
    ) "niri-tables: 止めた項目は、使わない: ${builtins.toJSON used} になった。正しくは [\"terminal\"]。";
    pkgs.emptyFile;
}
