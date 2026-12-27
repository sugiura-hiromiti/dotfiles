# file-associations の handler は、その Program を要求する。desktop entry や
# app を用意するのは、その Program。
{
  layers.features.file-associations.home =
    { config, lib, ... }:
    {
      dotfiles.features.file-associations.requests = lib.mkMerge (
        lib.mapAttrsToList (
          category: program:
          lib.optionalAttrs (program != null) {
            ${program} = "dotfiles.features.file-associations.handlers.${category} selects it";
          }
        ) config.dotfiles.features.file-associations.handlers
      );
    };
}
