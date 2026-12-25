# A handler of file-associations requests its Program, which provides the
# desktop entry or the app.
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
