# macOS の既定の app。macOS はこれを、Home Manager が書ける file ではなく、
# 自分の database に持つので、duti が表から設定する。Feature は、
# 自分が選んだ既定を足す。app を入れるのは、その app の Program。
{
  layers.base.launch-services.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (config.dotfiles.base.launch-services) types schemes;
      apps = lib.types.attrsOf lib.types.pathInStore;
      settings = "duti/default-apps";
      lsregister = "/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister";

      # duti は app を bundle ID で名指す。bundle ID は、
      # app 自身が持っている。
      setting = app: handled: ''
        id=$(PlistBuddy -c "Print :CFBundleIdentifier" "${app}/Contents/Info.plist")
        echo "$id ${handled}" >>"$out"
      '';

      # 表にある app を、Home Manager が写したもの。
      copies = map (
        app: "${config.home.homeDirectory}/${config.targets.darwin.copyApps.directory}/${baseNameOf app}"
      ) (lib.unique (lib.attrValues types ++ lib.attrValues schemes));
    in
    {
      options.dotfiles.base.launch-services = {
        types = lib.mkOption {
          type = apps;
          default = { };
          example = lib.literalExpression ''
            { ".mp4" = "''${pkgs.mpv}/Applications/mpv.app"; }
          '';
          description = ''
            The app that opens each file type by default. A file type is a file
            extension with its dot or a uniform type identifier. home.packages has
            to install the app.
          '';
        };
        schemes = lib.mkOption {
          type = apps;
          default = { };
          example = lib.literalExpression ''
            { http = "''${pkgs.firefox}/Applications/Firefox.app"; }
          '';
          description = ''
            The app that opens each URL scheme by default. home.packages has to
            install the app.
          '';
        };
      };

      config = lib.mkIf (types != { } || schemes != { }) {
        # macOS は、既定を変えるたびに利用者に確かめることがあるので、
        # switch が変更を頼むのは、表が変わったときだけ。もう一度頼むには
        # （利用者が断った後など）、この file を渡して duti を実行する。
        xdg.configFile.${settings} = {
          source = pkgs.runCommandLocal "default-apps" { nativeBuildInputs = [ pkgs.re-plistbuddy ]; } (
            lib.concatStrings (
              lib.mapAttrsToList (type: app: setting app "${type} all") types
              ++ lib.mapAttrsToList (scheme: app: setting app scheme) schemes
            )
          );
          onChange = ''${lib.getExe pkgs.duti} "${config.xdg.configHome}/${settings}"'';
        };

        # macOS が知らない app は、既定にできない。`-f` を付けると、
        # 更新日時が同じでも、macOS が app を読み直す。
        home.activation.registerApps = lib.hm.dag.entryBetween [ "onFilesChange" ] [ "copyApps" ] ''
          run ${lsregister} -f ${lib.escapeShellArgs copies}
        '';
      };
    };
}
