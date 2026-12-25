# Constructors of Features. Each one gets an interface with these switches:
#
# - `requestedBy`: the Features that need it, each with the reason. Features
#   write here instead of writing `enable`.
# - `enable`: the selection, which only Hosts write. Without a Host's value, it
#   is true while something requests the Feature.
# - `active`: read-only. The constructor sets it to `enable`, and to false
#   without a graphical session when the Feature needs one. The implementation
#   takes effect only while it is true, so a text-console configuration of a
#   Host that selects a graphical Feature generates nothing for it.
#
# Two contradictions stop the evaluation with a report: a Host's `false` for
# something that is requested, and a selection on a platform that `platforms`
# does not list.
#
# The Programs get the same switches from the mechanism
# (`nix/loader/interface.nix`).
{ lib }:
let
  # The names for `platforms`. They are the kernel names of nixpkgs.
  platformLabels = {
    linux = "Linux";
    darwin = "Darwin";
  };
in
{
  # The interface of a Feature, imported on every target from
  # `nix/modules/shared/features/<name>.nix`.
  #
  # - `platforms`: the platforms that support it, as a list of "linux" and
  #   "darwin". Null means every platform.
  # - `options`: its options that do not depend on the target, relative to
  #   `dotfiles.features.<name>`.
  # - `requests`: a function from the values of its options to the other
  #   Features that it needs, each with the reason. The names must not depend
  #   on the values, or the evaluation recurses: put the condition on the
  #   reason with `lib.mkIf`.
  mkFeature =
    {
      name,
      description,
      gui ? false,
      platforms ? null,
      options ? { },
      requests ? null,
    }:
    { config, pkgs, ... }:
    let
      path = "dotfiles.features.${name}";
      cfg = config.dotfiles.features.${name};
    in
    {
      imports = [
        # Declared apart, so that `options` declaring one of the switches stops
        # the evaluation as a second declaration.
        { options.dotfiles.features.${name} = options; }
      ];

      options.dotfiles.features.${name} = {
        enable = lib.mkEnableOption description // {
          default = cfg.requestedBy != { };
          defaultText = lib.literalExpression "config.${path}.requestedBy != { }";
        };
        requestedBy = lib.mkOption {
          type = lib.types.attrsOf lib.types.str;
          default = { };
          example.media = "plays video files";
          description = "The Features that need it, each with the reason. They enable it by default.";
        };
        active = lib.mkOption {
          type = lib.types.bool;
          readOnly = true;
          description =
            "Whether the implementation takes effect. The constructor sets it to `enable`"
            + lib.optionalString gui ", and to false without a graphical session (`dotfiles.base.identity.runtime.session`)"
            + ".";
        };
      };

      config = lib.mkMerge (
        [
          {
            dotfiles.features.${name}.active =
              cfg.enable && (!gui || config.dotfiles.base.identity.runtime.session == "gui");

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
            ++ lib.optional (platforms != null) {
              assertion = !cfg.enable || lib.elem pkgs.stdenv.hostPlatform.parsed.kernel.name platforms;
              message = "${path} is ${
                lib.concatMapStringsSep " and " (platform: platformLabels.${platform}) platforms
              }-only, but it is enabled on ${pkgs.stdenv.hostPlatform.system}.";
            };
          }
        ]
        ++ lib.optional (requests != null) (
          lib.mkIf cfg.active {
            dotfiles.features = lib.mapAttrs (_: reason: { requestedBy.${name} = reason; }) (requests cfg);
          }
        )
      );
    };

  # A module that implements a Feature. It is the result of the module's file,
  # which passes its `config`.
  #
  # - `implementation`: definitions that take effect while the Feature is
  #   active.
  # - `always`: definitions that always take effect, such as the registration
  #   of a Provider.
  # - `imports` and `options`: those of an ordinary module.
  implementFeature =
    {
      config,
      name,
      imports ? [ ],
      options ? { },
      always ? { },
      implementation ? { },
    }:
    {
      inherit imports options;
      config = lib.mkMerge [
        always
        (lib.mkIf config.dotfiles.features.${name}.active implementation)
      ];
    };
}
