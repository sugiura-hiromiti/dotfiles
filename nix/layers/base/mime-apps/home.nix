# Feature は、自分が選んだ既定を足し、Program は、自分の desktop entry の
# 関連付けを足す。app を入れるのは、その app の Program。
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
          description = "MIME type ごとの、既定で開く desktop entry。";
        };
        addedAssociations = lib.mkOption {
          type = entries;
          default = { };
          example."image/png" = "mpv.desktop";
          description = "MIME type ごとの、desktop file で宣言していないのに、それを開く desktop entry。";
        };
      };

      config.xdg.mimeApps = lib.mkIf (defaultApplications != { } || addedAssociations != { }) {
        enable = true;
        inherit defaultApplications;
        associations.added = addedAssociations;
      };
    };
}
