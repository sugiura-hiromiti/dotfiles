{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
  tables = import ../../../../lib/tables.nix { inherit lib; };
  cfg = config.dotfiles.programs.niri;
  paths = config.dotfiles.paths;
  kdlString = builtins.toJSON;
  regexFor = value: "^${lib.escapeRegex value}$";
  # Niri draws only the session table; it does not know who contributed.
  session = config.dotfiles.session;
  kdlArgs = lib.concatMapStringsSep " " kdlString;
  # attrValues lists the items in name order.
  enabled = table: lib.attrValues (tables.enabled table);
  sessionStartup = lib.concatMapStringsSep "\n" (item: "spawn-at-startup ${kdlArgs item.command}") (
    enabled session.startup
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
  ) (enabled session.binds);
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
  ) (enabled session.windowRules);
  niriConfig =
    pkgs.runCommandLocal "niri-config"
      {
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
          --replace-fail "~/Downloads/media/screenshots" "${paths.screenshotDirectory}" \
          --replace-fail "@sessionStartup@" "$sessionStartup" \
          --replace-fail "@sessionWindowRules@" "$sessionWindowRules" \
          --replace-fail "@sessionBinds@" "$sessionBinds" \
          --replace-fail "@absoluteInputConfig@" "$absoluteInputConfig"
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
mkProgram {
  inherit config;
  name = "niri";
  description = "the repository-managed niri configuration";

  options = {
    absoluteInputOutput = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Output for touchscreen and tablet input.";
    };
  };

  implementation = {
    assertions = [
      {
        assertion = config.home.file."${config.xdg.configHome}/niri".enable;
        message = "dotfiles.programs.niri.enable requires the Niri configuration deployment to remain enabled.";
      }
    ];

    xdg.configFile."niri" = {
      source = niriConfig;
      recursive = true;
    };

    # Satellite provides its own Xwayland; it does not require the independent
    # NixOS programs.xwayland switch.
    home.packages = [ pkgs.xwayland-satellite ];
  };
}
