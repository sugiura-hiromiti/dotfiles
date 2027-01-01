# macOS は、既定の app を、Home Manager が書ける file ではなく、自分の
# database に持つので、duti で設定する。Home Manager の `programs.infat` は、
# 使わない。file を見る app（Viewer の役割）しか変えず、編集する app
# （Editor）が残る。
{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (config.dotfiles.programs.duti) types schemes;
  settings = "duti/default-apps";
  lsregister = "/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister";

  # duti は、app を bundle ID で名指す。
  setting = app: handled: ''
    id=$(PlistBuddy -c "Print :CFBundleIdentifier" "${app}/Contents/Info.plist")
    echo "$id ${handled}" >>"$out"
  '';

  # 表にある app を、Home Manager が写したもの。
  copies = map (
    app: "${config.home.homeDirectory}/${config.targets.darwin.copyApps.directory}/${baseNameOf app}"
  ) (lib.unique (lib.attrValues types ++ lib.attrValues schemes));
in
lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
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
}
