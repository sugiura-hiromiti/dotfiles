# 項目を持ち寄る表（`library.tables`）のテスト。偽の表に、2 つの module が
# 項目を足す。
{ lib, config, ... }:
let
  inherit (config.library) tables;

  evaluate =
    host:
    (lib.evalModules {
      modules = [
        {
          options.binds = lib.mkOption {
            type = tables.tableOf {
              key = lib.mkOption { type = lib.types.str; };
            };
            default = { };
          };
        }
        {
          binds = {
            launcher.key = lib.mkDefault "Mod+Space";
            terminal.key = lib.mkDefault "Mod+T";
          };
        }
        { binds.browser.key = lib.mkDefault "Mod+B"; }
        { binds = host; }
      ];
    }).config.binds;
  keys = table: lib.mapAttrsToList (_: item: item.key) (tables.enabled table);
  uniqueKeys =
    table:
    tables.uniqueField {
      path = "fake.binds";
      field = "key";
      inherit table;
    };

  clash.browser.key = "Mod+Space";
  resolved = lib.recursiveUpdate clash { launcher.enable = false; };

  expect =
    name: actual: expected:
    lib.assertMsg (
      actual == expected
    ) "library-tables: ${name}: ${builtins.toJSON actual} になった。正しくは ${builtins.toJSON expected}。";
in
{
  library.tests.tables =
    assert expect "有効な項目を、名前の順に読む" (keys (evaluate { })) [
      "Mod+B"
      "Mod+Space"
      "Mod+T"
    ];
    assert expect "Host が、1 つの項目を止め、別の項目を変える"
      (keys (evaluate {
        browser.enable = false;
        terminal.key = "Mod+Return";
      }))
      [
        "Mod+Space"
        "Mod+Return"
      ];
    assert expect "値が違えば、報告しない" (uniqueKeys (evaluate { })).assertion true;
    assert expect "有効な 2 つの項目が同じ値を持てば、報告する"
      {
        inherit (uniqueKeys (evaluate clash)) assertion message;
      }
      {
        assertion = false;
        message = "fake.binds の 2 つ以上の項目が、同じ key を持つ（Mod+Space: browser, launcher）。1 つだけを残して enable = false にするか、key を変える。";
      };
    assert expect "止めた項目は、数えない" (uniqueKeys (evaluate resolved)).assertion true;
    true;
}
