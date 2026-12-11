{ config, lib, ... }:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) implementFeature;
  cfg = config.dotfiles.features.fileAssociations;
in
implementFeature {
  inherit config;
  name = "fileAssociations";
  imports = [
    ../../shared/features/file-associations.nix
    ./file-associations/linux.nix
  ];

  # A handler requests its Program, which provides the desktop entry.
  implementation.dotfiles.programs = lib.mkMerge (
    lib.mapAttrsToList (
      category: program:
      lib.optionalAttrs (program != null) {
        ${program}.requestedBy."fileAssociations.${category}" =
          "dotfiles.features.fileAssociations.handlers.${category} selects it";
      }
    ) cfg.handlers
  );
}
