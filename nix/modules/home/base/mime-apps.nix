# The default applications of the desktop. Features add the entries that they
# select, and the applications come from their Programs.
{ config, lib, ... }:
let
  inherit (config.dotfiles.mimeApps) defaultApplications;
in
{
  options.dotfiles.mimeApps.defaultApplications = lib.mkOption {
    # The type of the upstream option.
    type = lib.types.attrsOf (
      lib.types.coercedTo (lib.types.either (lib.types.listOf lib.types.str) lib.types.str) lib.toList (
        lib.types.listOf lib.types.str
      )
    );
    default = { };
    example."text/html" = "firefox.desktop";
    description = "The desktop entries that open each MIME type by default.";
  };

  config.xdg.mimeApps = lib.mkIf (defaultApplications != { }) {
    enable = true;
    inherit defaultApplications;
  };
}
