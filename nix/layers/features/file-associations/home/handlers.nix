# handler の desktop entry や .app は、その Program が用意する。
{
  layers.features.file-associations.home =
    { config, lib, ... }:
    {
      dotfiles.features.file-associations.requests = lib.mkMerge (
        lib.mapAttrsToList (
          category: program:
          lib.optionalAttrs (program != null) {
            ${program} = "dotfiles.features.file-associations.handlers.${category} で選んでいる";
          }
        ) config.dotfiles.features.file-associations.handlers
      );
    };
}
