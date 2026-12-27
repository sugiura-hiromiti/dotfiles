# desktop の既定の app と、desktop file が宣言していない MIME type を開く
# desktop entry。Feature は、自分が選んだ既定を足し、Program は、
# 自分の desktop entry の関連付けを足す。app を入れるのは、
# その app の Program。
{
  layers.base.mime-apps.home =
    { config, lib, ... }:
    let
      inherit (config.dotfiles.base.mime-apps) defaultApplications addedAssociations;
      # 上流の option の型。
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
