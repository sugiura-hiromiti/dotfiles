# The entry that holds the values that tell the configurations apart, which
# the mechanism writes, read-only (docs/flake-modules.md 3), with what a
# configuration knows of the other ones of its Host (`targets`). Until the
# mechanism assembles the configurations, the old assembly writes them
# (`identityModule` in `nix/configurations/common.nix`).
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

        host = lib.mkOption {
          type = lib.types.str;
          readOnly = true;
          description = "The Host of this configuration.";
        };

        deployment = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          readOnly = true;
          description = "The deployment of the Host that this system is. Null in a Home, which is the same on every deployment of its Host.";
        };

        account = lib.mkOption {
          type = lib.types.str;
          readOnly = true;
          description = "The account of this configuration: the one that a Home is for, or the primary account of the Host of a system.";
        };

        targets = lib.mkOption {
          type = lib.types.listOf (
            lib.types.enum [
              "home"
              "nixos"
              "darwin"
            ]
          );
          readOnly = true;
          description = "The kinds of configuration that the flake has for the Host. A Home reads here whether a NixOS system of the flake runs below it.";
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
