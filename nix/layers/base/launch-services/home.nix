# The default apps of macOS. macOS keeps them in a database of its own, not in
# a file that Home Manager could write, so duti sets them from the table.
# Features add the defaults that they select, and the apps come from their
# Programs.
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

      # duti names an app by its bundle ID, which the app itself states.
      setting = app: handled: ''
        id=$(PlistBuddy -c "Print :CFBundleIdentifier" "${app}/Contents/Info.plist")
        echo "$id ${handled}" >>"$out"
      '';

      # The copies that Home Manager makes of the apps in the table.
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
        # macOS may ask the user to confirm each default, so a switch requests them
        # only when the table changes. Running duti with this file requests them
        # again, for example after the user declined one.
        xdg.configFile.${settings} = {
          source = pkgs.runCommandLocal "default-apps" { nativeBuildInputs = [ pkgs.re-plistbuddy ]; } (
            lib.concatStrings (
              lib.mapAttrsToList (type: app: setting app "${type} all") types
              ++ lib.mapAttrsToList (scheme: app: setting app scheme) schemes
            )
          );
          onChange = ''${lib.getExe pkgs.duti} "${config.xdg.configHome}/${settings}"'';
        };

        # An app that macOS does not know cannot become a default. -f makes macOS
        # read an app again even if its modification date is the same.
        home.activation.registerApps = lib.hm.dag.entryBetween [ "onFilesChange" ] [ "copyApps" ] ''
          run ${lsregister} -f ${lib.escapeShellArgs copies}
        '';
      };
    };
}
