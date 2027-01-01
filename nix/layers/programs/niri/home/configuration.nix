# `config/` の設定に、Feature が足した項目（`../options.nix`）を
# 差し込む。
{
  config,
  lib,
  pkgs,
  library,
  ...
}:
let
  inherit (library) tables;
  cfg = config.dotfiles.programs.niri;
  kdlString = builtins.toJSON;
  regexFor = value: "^${lib.escapeRegex value}$";
  kdlArgs = lib.concatMapStringsSep " " kdlString;
  # attrValues は、項目を名前の順に並べる。
  enabled = table: lib.attrValues (tables.enabled table);
  sessionStartup = lib.concatMapStringsSep "\n" (item: "spawn-at-startup ${kdlArgs item.command}") (
    enabled cfg.startup
  );
  sessionBinds = lib.concatMapStringsSep "\n" (
    bind:
    let
      properties = lib.concatStrings [
        (lib.optionalString (bind.title != null) " hotkey-overlay-title=${kdlString bind.title}")
        (lib.optionalString (!bind.repeat) " repeat=false")
        (lib.optionalString bind.allowWhenLocked " allow-when-locked=true")
      ];
    in
    "    ${bind.key}${properties} { spawn ${kdlArgs bind.command}; }"
  ) (enabled cfg.binds);
  sessionWindowRules = lib.concatMapStringsSep "\n" (
    rule:
    lib.concatStringsSep "\n" (
      [
        "window-rule {"
        "    match app-id=${kdlString (regexFor rule.appId)}"
      ]
      ++ lib.optional (rule.floating != null) "    open-floating ${lib.boolToString rule.floating}"
      ++ lib.optional (
        rule.width != null
      ) "    default-column-width { proportion ${builtins.toJSON rule.width}; }"
      ++ lib.optional (
        rule.height != null
      ) "    default-window-height { proportion ${builtins.toJSON rule.height}; }"
      ++ [ "}" ]
    )
  ) (enabled cfg.windowRules);
  niriConfig =
    pkgs.runCommandLocal "niri-config"
      {
        nativeBuildInputs = [ pkgs.niri ];
        inherit
          absoluteInputConfig
          sessionStartup
          sessionBinds
          sessionWindowRules
          ;
      }
      ''
        mkdir -p "$out"
        cp -R "${./config}/." "$out/"
        chmod -R u+w "$out"
        substituteInPlace "$out/config.kdl" \
          --replace-fail "~/Downloads/media/screenshots" "${config.home.homeDirectory}/${library.directories.relative.screenshots}" \
          --replace-fail "@sessionStartup@" "$sessionStartup" \
          --replace-fail "@sessionWindowRules@" "$sessionWindowRules" \
          --replace-fail "@sessionBinds@" "$sessionBinds" \
          --replace-fail "@absoluteInputConfig@" "$absoluteInputConfig"
        # niri は、誤りのある設定では起動しない。
        niri validate --config "$out/config.kdl"
      '';
  absoluteInputConfig = lib.optionalString (cfg.absoluteInputOutput != null) ''
    touch {
      map-to-output ${kdlString cfg.absoluteInputOutput}
    }
    tablet {
      map-to-output ${kdlString cfg.absoluteInputOutput}
    }
  '';
in
{
  # 1 つの key に 2 つ割り当てると、Niri は設定の全体を拒む。
  assertions = [
    (tables.uniqueField {
      path = "dotfiles.programs.niri.binds";
      field = "key";
      table = cfg.binds;
    })
  ];

  # 既定の app は、それぞれの Program が書く。text console には、これを
  # 読む desktop がない。
  xdg.mimeApps.enable = true;

  xdg.configFile."niri" = {
    source = niriConfig;
    recursive = true;
  };

  # 自分の Xwayland を持っているので、NixOS の programs.xwayland は
  # 要らない。
  home.packages = [ pkgs.xwayland-satellite ];
}
