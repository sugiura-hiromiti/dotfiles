# Constructors of the Feature and Program interfaces. Each returns a module
# that declares the switches of one Feature or Program:
#
# - `enable`: the selection, which Hosts write.
# - `active`: read-only. The constructor sets it to `enable`, and to false
#   without a graphical session when the Feature or Program needs one. The
#   implementation takes effect only while it is true, so a text-console
#   configuration of a Host that selects a graphical Feature generates nothing
#   for it.
{ lib }:
let
  mkInterface =
    {
      kind,
      name,
      description,
      gui,
      options,
    }:
    { config, ... }:
    let
      cfg = config.dotfiles.${kind}.${name};
    in
    {
      imports = [
        ../modules/shared/runtime.nix
        # Declared apart, so that `options` declaring `enable` or `active`
        # stops the evaluation as a second declaration.
        { options.dotfiles.${kind}.${name} = options; }
      ];

      options.dotfiles.${kind}.${name} = {
        enable = lib.mkEnableOption description;
        active = lib.mkOption {
          type = lib.types.bool;
          readOnly = true;
          description =
            "Whether the implementation takes effect. The constructor sets it to `enable`"
            + lib.optionalString gui ", and to false without a graphical session (`dotfiles.runtime.session`)"
            + ".";
        };
      };

      config.dotfiles.${kind}.${name}.active =
        cfg.enable && (!gui || config.dotfiles.runtime.session == "gui");
    };
in
{
  # The interface of a Feature, imported on every target from
  # `nix/modules/shared/features/<name>.nix`. `options` holds the Feature's
  # options that do not depend on the target.
  mkFeature =
    {
      name,
      description,
      gui ? false,
      options ? { },
    }:
    mkInterface {
      kind = "features";
      inherit
        name
        description
        gui
        options
        ;
    };

  # The switches of a Program. The Program's module declares its other options.
  mkProgram =
    {
      name,
      description,
      gui ? false,
    }:
    mkInterface {
      kind = "programs";
      inherit name description gui;
      options = { };
    };
}
