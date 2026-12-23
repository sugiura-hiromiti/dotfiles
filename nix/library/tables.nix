# Contribution tables: options to which several modules add named items, and
# which one reader uses. The base layer declares them.
{ lib, ... }:
{
  library.tables = rec {
    # The type of a table whose items have `options`. Each item stands alone,
    # so a Host turns off one contribution with `enable = false` and keeps the
    # rest.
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

    # The items that the reader uses.
    enabled = lib.filterAttrs (_: item: item.enable);

    # The report for a table whose reader accepts each value of `field` only
    # once. `path` is the option of the table.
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
