# The Darwin adapter of file-associations: the default apps of macOS, which
# base hands to it.
{ config, ... }:
let
  inherit (config.layers.features.file-associations.values) automatic;
in
{
  layers.features.file-associations.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.dotfiles.features.file-associations;

      # The app of each Program in `choices`, a category of the handlers to a
      # Program or null, for each file type or URL scheme (`kind`) of its
      # category.
      entriesOf =
        kind:
        lib.concatMapAttrs (
          category: program:
          let
            handler = config.dotfiles.base.providers.handler.${program}.darwin;
          in
          lib.optionalAttrs (program != null && handler != null) (
            lib.genAttrs (handler.${kind}.${category} or [ ]) (_: handler.app)
          )
        );
    in
    {
      # Each type and scheme takes the app of the last source that names it.
      config = lib.mkIf (cfg.active && pkgs.stdenv.hostPlatform.isDarwin) {
        dotfiles.base.launch-services = lib.genAttrs [ "types" "schemes" ] (
          kind: entriesOf kind (automatic config) // entriesOf kind cfg.handlers
        );
      };
    };
}
