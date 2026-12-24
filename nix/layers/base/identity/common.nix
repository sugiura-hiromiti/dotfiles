# The entry that holds the values that tell the configurations apart, which
# the mechanism writes, read-only (docs/flake-modules.md 3). Until the
# mechanism assembles the configurations, the old assembly writes them
# (`runtimeModule` in `nix/configurations/common.nix`).
{ config, ... }:
let
  inherit (config.layers.base.identity.values) runtime;
in
{
  layers.base.identity.common =
    { lib, ... }:
    {
      options.dotfiles.base.identity = {
        name = lib.mkOption {
          type = lib.types.str;
          readOnly = true;
          description = "The name of this configuration among the flake's configurations of its kind. A Home inside a NixOS system has the name of its account's Home configuration.";
        };

        runtime = {
          theme = lib.mkOption {
            type = lib.types.enum (lib.attrNames runtime.themes);
            readOnly = true;
            description = "The theme of this configuration.";
          };

          session = lib.mkOption {
            type = lib.types.enum (lib.attrNames runtime.sessions);
            readOnly = true;
            description = "The session of this configuration: a graphical session or a text console.";
          };
        };
      };
    };
}
