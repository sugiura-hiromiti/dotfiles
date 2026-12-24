# The default applications of the desktop, and the entries that open MIME types
# their desktop files do not declare. Features add the defaults that they
# select, Programs add the associations of their own entries, and the
# applications come from their Programs.
{
  layers.base.mime-apps.home =
    { config, lib, ... }:
    let
      inherit (config.dotfiles.base.mime-apps) defaultApplications addedAssociations;
      # The type of the upstream options.
      entries = lib.types.attrsOf (
        lib.types.coercedTo (lib.types.either (lib.types.listOf lib.types.str) lib.types.str) lib.toList (
          lib.types.listOf lib.types.str
        )
      );
    in
    {
      options.dotfiles.base.mime-apps = {
        defaultApplications = lib.mkOption {
          type = entries;
          default = { };
          example."text/html" = "firefox.desktop";
          description = "The desktop entries that open each MIME type by default.";
        };
        addedAssociations = lib.mkOption {
          type = entries;
          default = { };
          example."image/png" = "mpv.desktop";
          description = ''
            Desktop entries that open each MIME type although their desktop files
            do not declare it.
          '';
        };
      };

      config.xdg.mimeApps = lib.mkIf (defaultApplications != { } || addedAssociations != { }) {
        enable = true;
        inherit defaultApplications;
        associations.added = addedAssociations;
      };
    };
}
