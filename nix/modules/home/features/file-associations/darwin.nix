# The Darwin adapter of fileAssociations: the default apps of macOS, which
# base hands to it.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) implementFeature;
  cfg = config.dotfiles.features.fileAssociations;
  automatic = import ./automatic.nix { inherit config lib; };

  # The app of each Program in `choices`, a category of the handlers to a
  # Program or null, for each file type or URL scheme (`kind`) of its category.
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
implementFeature {
  inherit config;
  name = "fileAssociations";

  # Each type and scheme takes the app of the last source that names it.
  implementation.dotfiles.base.launch-services = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin (
    lib.genAttrs [ "types" "schemes" ] (kind: entriesOf kind automatic // entriesOf kind cfg.handlers)
  );
}
