# 項目を持ち寄る表（`library.tables`）のテスト。偽の表に、Program の役の module が
# 項目を足し、Host の役の module が変える。
{
  lib,
  library,
  pkgs,
  ...
}:
let
  inherit (library) tables;

  evaluate =
    host:
    (lib.evalModules {
      modules = [
        {
          options.binds = lib.mkOption {
            type = tables.tableOf {
              key = lib.mkOption { type = lib.types.str; };
            };
          };
        }
        {
          binds = {
            launcher.key = "Mod+Space";
            terminal.key = "Mod+T";
          };
        }
        { binds = host; }
      ];
    }).config.binds;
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
    ) "niri-tables: ${name}: ${builtins.toJSON actual} になった。正しくは ${builtins.toJSON expected}。";
in
{
  checks.niri-tables =
    assert expect "止めた項目は、使わない" (lib.attrNames (
      tables.enabled (evaluate {
        launcher.enable = false;
      })
    )) [ "terminal" ];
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
    pkgs.emptyFile;
}
