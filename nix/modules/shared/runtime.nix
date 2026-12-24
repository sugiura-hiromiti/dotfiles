# The runtime context of a configuration. The assembly
# (`nix/configurations/`) sets it once for each configuration; every other
# module only reads it. It repeats `dotfiles.base.identity.runtime`
# (`nix/layers/base/identity/`) for the modules that read it here, until they
# move to the layers (docs/flake-modules.md 5).
{ lib, ... }:
let
  runtimeContexts = import ../../runtime-contexts.nix;
in
{
  options.dotfiles.runtime = {
    theme = lib.mkOption {
      type = lib.types.enum (lib.attrNames runtimeContexts.themes);
      readOnly = true;
      description = "Theme of this configuration.";
    };

    session = lib.mkOption {
      type = lib.types.enum (lib.attrNames runtimeContexts.sessions);
      readOnly = true;
      description = "Session of this configuration: a graphical session or a text console.";
    };
  };
}
