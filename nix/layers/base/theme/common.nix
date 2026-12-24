# The theme of a configuration on every target. The flavor follows the
# runtime theme (`dotfiles.base.identity.runtime.theme`); this file is the
# only place that maps a runtime theme to a Catppuccin flavor.
{
  layers.base.theme.common =
    { config, lib, ... }:
    let
      flavors = {
        light = "latte";
        dark = "frappe";
      };
    in
    {
      options.dotfiles.base.theme.flavor = lib.mkOption {
        type = lib.types.enum (lib.attrValues flavors);
        readOnly = true;
        description = "Catppuccin flavor of this configuration, derived from `dotfiles.base.identity.runtime.theme`. Programs that need colors read it.";
      };

      # A definition rather than the default, so that a second definition stops
      # the evaluation.
      config.dotfiles.base.theme.flavor = flavors.${config.dotfiles.base.identity.runtime.theme};
    };
}
