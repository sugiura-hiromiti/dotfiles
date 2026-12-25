# The switches and the requests of a unit that others request, a Feature or a
# Program, in a configuration of `class`. The mechanism declares them in the
# entry of the unit, `dotfiles.<layer>.<name>`, from the name of its
# directory and its `interface`, so that no file of the unit writes its name
# as a value (docs/flake-modules.md 4.1 and 4.2):
#
# - `requests.<name>`: the units of its own layer and the layers below that
#   the unit needs, by name, each with the reason. A unit writes its requests
#   here, and the reasons that it gives one unit merge.
# - `requestedBy`: what needs the unit, each with the reason. The mechanism
#   writes there the requests of the units that are active, by their names.
#   Until the Features move to `nix/layers/`, the old Features write it too.
#   It enables the unit by default.
# - `enable`: the selection, which a Host writes. Without one, it is true
#   while something requests the unit.
# - `active`: read-only. It is `enable`, and false without a graphical
#   session when the unit needs one (`interface.gui`). A module of the unit
#   takes effect only while it is true, so a text-console configuration of a
#   Host that selects a graphical unit generates nothing for it.
#
# A request names a unit without its layer, so a Feature and a Program do not
# share a name: a Feature is named for its purpose, and a Program for its app
# (docs/flake-modules.md 3).
#
# Four contradictions fail an assertion: a Host's `false` for a unit that is
# requested; in a Home configuration, a selection on a platform that
# `interface.platforms` does not list (a NixOS or nix-darwin configuration
# runs on the platform of its class); a request for a name that no unit of
# its own layer or the layers below has in the configuration, because the
# unit is not there, is an old Feature, or is in a layer above; and a Program
# with the name of a Feature, which a request would reach together with it.
#
# To find what requests a unit, the mechanism evaluates the conditions of all
# the requests of the units that may request it. A condition that reads a
# switch of a Feature or a Program can read what it decides: the evaluation
# then stops, as a cycle of requests does (docs/flake-modules.md 4.5). So a
# request is not under `active` either: the mechanism counts only the requests
# of the units that are active.
{ lib }:
{
  layer,
  name,
  interface,
  class,
}:
let
  inherit (import ./file.nix { inherit lib; }) quote;
  path = "dotfiles.${layer}.${name}";
  kinds = {
    features = "Feature";
    programs = "Program";
  };
  kind = kinds.${layer};
  # The layers whose units others request, from top to bottom
  # (docs/flake-modules.md 3): a unit requests units of its own layer and the
  # ones below, and units of its own layer and the ones above request it (4.2).
  requested = [
    "features"
    "programs"
  ];
  position = lib.lists.findFirstIndex (other: other == layer) null requested;
  below = lib.drop position requested;
  above = lib.take (position + 1) requested;
  # What the unit may request: "Features and Programs", or "Programs".
  targets = lib.concatMapStringsSep " and " (other: "${kinds.${other}}s") below;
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
        # The units of `layers` that take requests in this configuration: those
        # whose switches the mechanism declares.
        takers =
          layers:
          lib.concatMap (
            other:
            lib.attrNames (lib.filterAttrs (_: entry: entry ? requests) (config.dotfiles.${other} or { }))
          ) layers;
        # The requests for names that no unit of the layers below takes.
        unknown = lib.subtractLists (takers below) (lib.attrNames cfg.requests);
        # The units of the layers above that have the name of this one.
        shared = lib.filter (other: lib.elem name (takers [ other ])) (lib.remove layer above);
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
            description = "What needs the ${kind}, by name, each with the reason: the units that request it while they are active. It enables the ${kind} by default.";
          };
          active = lib.mkOption {
            type = lib.types.bool;
            readOnly = true;
            description =
              "Whether the modules of the ${kind} take effect. The mechanism sets it to `enable`"
              + lib.optionalString interface.gui ", and to false without a graphical session (`dotfiles.base.identity.runtime.session`)"
              + ".";
          };
          requests = lib.mkOption {
            type = lib.types.attrsOf (lib.types.separatedString "; ");
            default = { };
            example.mpv = "plays video files";
            description = "The ${targets} that the ${kind} needs, by name, each with the reason. While the ${kind} is active, the mechanism writes the reason in their `requestedBy`, under the name of the ${kind}.";
          };
        };

        config = {
          dotfiles.${layer}.${name} = {
            active = cfg.enable && (!interface.gui || config.dotfiles.base.identity.runtime.session == "gui");
            # The requests of the units of this layer and the layers above,
            # which a configuration may not have.
            requestedBy = lib.mkMerge (
              map (
                other:
                lib.concatMapAttrs (
                  requester: entry:
                  lib.optionalAttrs ((entry.requests or { }) ? ${name} && entry.active) {
                    ${requester} = entry.requests.${name};
                  }
                ) (config.dotfiles.${other} or { })
              ) above
            );
          };

          assertions = [
            {
              assertion = cfg.enable || cfg.requestedBy == { };
              message = "${path}.enable is false, but requested by: ${
                lib.concatStringsSep ", " (
                  lib.mapAttrsToList (requester: reason: "${requester} (${reason})") cfg.requestedBy
                )
              }";
            }
            {
              assertion = unknown == [ ];
              message = "${path} requests ${quote unknown}, but a request reaches only the ${targets} whose switches the mechanism declares, and this configuration has none by that name: the unit is not in it, is an old Feature, or is in a layer above (docs/flake-modules.md 4.2).";
            }
            {
              assertion = shared == [ ];
              message = "${path} has the name of ${
                quote (map (other: "dotfiles.${other}.${name}") shared)
              }, but a request names a unit without its layer, and would reach both: a Feature is named for its purpose, and a Program for its app. Rename one (docs/flake-modules.md 3).";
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
