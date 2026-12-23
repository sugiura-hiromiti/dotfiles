# The test of the contribution tables (`library.tables`): a fake table that
# two modules contribute to.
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
    ) "library-tables: ${name}: got ${builtins.toJSON actual}, not ${builtins.toJSON expected}";
in
{
  library.tests.tables =
    assert expect "the enabled items are read in name order" (keys (evaluate { })) [
      "Mod+B"
      "Mod+Space"
      "Mod+T"
    ];
    assert expect "a Host turns off one item and changes another"
      (keys (evaluate {
        browser.enable = false;
        terminal.key = "Mod+Return";
      }))
      [
        "Mod+Space"
        "Mod+Return"
      ];
    assert expect "different values are not reported" (uniqueKeys (evaluate { })).assertion true;
    assert expect "a value in two enabled items is reported"
      {
        inherit (uniqueKeys (evaluate clash)) assertion message;
      }
      {
        assertion = false;
        message = "fake.binds has the same key in more than one item (Mod+Space: browser, launcher); set enable = false on all but one of them, or change the key.";
      };
    assert expect "an item that is turned off does not count" (uniqueKeys (evaluate resolved)).assertion
      true;
    true;
}
