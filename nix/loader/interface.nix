# The switches of a unit that others request, a Feature or a Program, in a
# configuration of `class`. The mechanism declares them in the entry of the
# unit, `dotfiles.<layer>.<name>`, from the name of its directory and its
# `interface`, so that no file of the unit writes its name as a value
# (docs/flake-modules.md 4.1):
#
# - `requestedBy`: what needs the unit, each with the reason. It enables the
#   unit by default. Until the Features move to `nix/layers/`, the old
#   Features write it.
# - `enable`: the selection, which a Host writes. Without one, it is true
#   while something requests the unit.
# - `active`: read-only. It is `enable`, and false without a graphical
#   session when the unit needs one (`interface.gui`). A module of the unit
#   takes effect only while it is true, so a text-console configuration of a
#   Host that selects a graphical unit generates nothing for it.
#
# Two contradictions fail an assertion: a Host's `false` for a unit that is
# requested, and, in a Home configuration, a selection on a platform that
# `interface.platforms` does not list. A NixOS or nix-darwin configuration
# runs on the platform of its class.
{ lib }:
{
  layer,
  name,
  interface,
  class,
}:
let
  path = "dotfiles.${layer}.${name}";
  kind =
    {
      features = "Feature";
      programs = "Program";
    }
    .${layer};
  # The names for `platforms`, which are the kernel names of nixpkgs.
  platformLabels = {
    linux = "Linux";
    darwin = "Darwin";
  };
in
{
  _file = "the switches of `${path}`, which the mechanism declares (nix/loader/interface.nix)";
  imports = [
    (
      { config, pkgs, ... }:
      let
        cfg = config.dotfiles.${layer}.${name};
      in
      {
        options.dotfiles.${layer}.${name} = {
          enable = lib.mkEnableOption "the ${kind} ${name}" // {
            default = cfg.requestedBy != { };
            defaultText = lib.literalExpression "config.${path}.requestedBy != { }";
          };
          requestedBy = lib.mkOption {
            type = lib.types.attrsOf lib.types.str;
            default = { };
            example.media = "plays video files";
            description = "What needs the ${kind}, each with the reason. It enables the ${kind} by default.";
          };
          active = lib.mkOption {
            type = lib.types.bool;
            readOnly = true;
            description =
              "Whether the modules of the ${kind} take effect. The mechanism sets it to `enable`"
              + lib.optionalString interface.gui ", and to false without a graphical session (`dotfiles.base.identity.runtime.session`)"
              + ".";
          };
        };

        config = {
          dotfiles.${layer}.${name}.active =
            cfg.enable && (!interface.gui || config.dotfiles.base.identity.runtime.session == "gui");

          assertions = [
            {
              assertion = cfg.enable || cfg.requestedBy == { };
              message = "${path}.enable is false, but requested by: ${
                lib.concatStringsSep ", " (
                  lib.mapAttrsToList (requester: reason: "${requester} (${reason})") cfg.requestedBy
                )
              }";
            }
          ]
          ++ lib.optional (class == "home" && interface.platforms != null) {
            assertion = !cfg.enable || lib.elem pkgs.stdenv.hostPlatform.parsed.kernel.name interface.platforms;
            message = "${path} is ${
              lib.concatMapStringsSep " and " (platform: platformLabels.${platform}) interface.platforms
            }-only, but it is enabled on ${pkgs.stdenv.hostPlatform.system}.";
          };
        };
      }
    )
  ];
}
