{
  lib,
  pkgs,
  home-manager,
}:
let
  evaluate =
    settings:
    (home-manager.lib.homeManagerConfiguration {
      inherit pkgs;
      modules = [
        ../../modules/shared/runtime.nix
        ../../modules/home/base/paths.nix
        ../../modules/home/base/session.nix
        ../../modules/home/features/session-gui.nix
        ../../modules/home/features/noctalia-shell.nix
        ../../modules/home/features/osk.nix
        ../../modules/home/features/terminal.nix
        ../../modules/home/programs/alacritty
        ../../modules/home/programs/fcitx5
        ../../modules/home/programs/ironbar
        ../../modules/home/programs/libskk
        ../../modules/home/programs/niri
        ../../modules/home/programs/omniwm
        ../../modules/home/programs/wvkbd
        {
          home = {
            username = "session-gui-test";
            homeDirectory = "/home/session-gui-test";
            stateVersion = "26.05";
          };
          dotfiles.runtime = {
            theme = "dark";
            session = "gui";
          };
          dotfiles.features.terminal.provider = lib.mkDefault "alacritty";
        }
        settings
      ];
    }).config;

  independentNiri = evaluate { dotfiles.programs.niri.enable = true; };
  disabled = evaluate { };
  feature = evaluate { dotfiles.features.sessionGui.enable = true; };
  shellFeature = evaluate {
    dotfiles.programs.niri.enable = true;
    dotfiles.features.noctaliaShell.enable = true;
  };
  overriddenShellFeature = evaluate {
    dotfiles.programs.niri.enable = true;
    dotfiles.features.noctaliaShell.enable = true;
    programs.noctalia.enable = lib.mkForce false;
  };
  # The session items come from the Feature, so the shared Program alone adds
  # nothing to the session.
  directShell = evaluate {
    dotfiles.programs.niri.enable = true;
    programs.noctalia.enable = true;
  };
  systemdShell = evaluate {
    dotfiles.programs.niri.enable = true;
    dotfiles.features.noctaliaShell.enable = true;
    programs.noctalia.systemd.enable = true;
  };
  shellItemOptOut = evaluate {
    dotfiles = {
      programs.niri.enable = true;
      features.noctaliaShell.enable = true;
      session.binds.noctalia-clipboard.enable = false;
    };
  };
  disabledStartup = evaluate {
    dotfiles = {
      programs.niri.enable = true;
      features.noctaliaShell.enable = true;
      session.startup.noctalia.enable = false;
    };
  };
  terminal = evaluate {
    dotfiles.programs.niri.enable = true;
    dotfiles.features.terminal = {
      enable = true;
      provider = "alacritty";
    };
  };
  terminalStartupOptOut = evaluate {
    dotfiles = {
      programs.niri.enable = true;
      features.terminal.enable = true;
      session.startup.terminal.enable = false;
    };
  };
  terminalOptOut = evaluate {
    dotfiles = {
      programs.niri.enable = true;
      features.terminal.enable = true;
      session = {
        startup.terminal.enable = false;
        binds.terminal.enable = false;
        windowRules.terminal-floating.enable = false;
      };
    };
  };
  # The Terminal defines its fields as defaults, so a Host's normal-priority
  # key replaces the contributed one instead of conflicting with it.
  terminalRebound = evaluate {
    dotfiles = {
      programs.niri.enable = true;
      features.terminal.enable = true;
      session.binds.terminal.key = "Mod+Return";
    };
  };
  shellWithTerminal = evaluate {
    dotfiles = {
      programs.niri.enable = true;
      features = {
        noctaliaShell.enable = true;
        terminal = {
          enable = true;
          provider = "alacritty";
        };
      };
    };
  };
  blockedNiri = evaluate {
    dotfiles.features.sessionGui.enable = true;
    dotfiles.programs.niri.enable = false;
  };
  # Any module can contribute. Disabled items are neither drawn nor checked
  # for duplicate keys.
  rendered = evaluate {
    dotfiles.programs.niri.enable = true;
    dotfiles.session = {
      startup = {
        quoted.command = [
          "test-app"
          "--title"
          "a \"b\" c\\d"
        ];
        off = {
          enable = false;
          command = [ "never-started" ];
        };
      };
      binds = {
        full = {
          key = "Mod+Shift+X";
          command = [
            "test-app"
            "x y"
          ];
          title = "Run \"X\"";
          repeat = false;
          allowWhenLocked = true;
        };
        plain = {
          key = "Mod+Shift+Y";
          command = [ "test-app" ];
        };
        offDuplicate = {
          enable = false;
          key = "Mod+Shift+X";
          command = [ "never-bound" ];
        };
      };
      windowRules.partial = {
        appId = "a.b+c";
        floating = false;
        width = 0.45;
      };
    };
  };
  duplicateKey = evaluate {
    dotfiles.programs.niri.enable = true;
    dotfiles.session.binds = {
      first = {
        key = "Mod+Shift+X";
        command = [ "a" ];
      };
      second = {
        key = "Mod+Shift+X";
        command = [ "b" ];
      };
    };
  };
  niriOwners = [
    {
      name = "sessionGui Feature";
      settings.dotfiles.features.sessionGui.enable = true;
    }
    {
      name = "direct Niri Program";
      settings.dotfiles.programs.niri.enable = true;
    }
  ];
  blockedDeployments = lib.concatMap (owner: [
    {
      name = "${owner.name} with xdg.configFile.niri.enable = false";
      config = evaluate {
        config = lib.mkMerge [
          owner.settings
          { xdg.configFile.niri.enable = false; }
        ];
      };
    }
    {
      name = "${owner.name} with a disabled backing home.file";
      config = evaluate {
        config = lib.mkMerge [
          owner.settings
          { home.file."/home/session-gui-test/.config/niri".enable = lib.mkForce false; }
        ];
      };
    }
  ]) niriOwners;
  customNiriSource = pkgs.writeTextDir "config.kdl" "// Custom Niri configuration\n";
  customDeployments = map (owner: {
    name = "${owner.name} with a custom XDG_CONFIG_HOME and Niri source";
    config = evaluate {
      config = lib.mkMerge [
        owner.settings
        {
          xdg.configHome = "/home/session-gui-test/custom-config";
          xdg.configFile.niri.source = lib.mkForce customNiriSource;
        }
      ];
    };
  }) niriOwners;
  sharedPrograms = evaluate {
    dotfiles.features.sessionGui.enable = false;
    dotfiles.programs = {
      niri.enable = true;
      fcitx5.enable = true;
      fcitx5.packages = [ pkgs.hello ];
      ironbar.enable = true;
      libskk.enable = true;
      omniwm.enable = true;
    };
    programs.noctalia.enable = true;
  };
  unsupportedSession =
    builtins.tryEval
      (evaluate {
        dotfiles.features.sessionGui.session = "unsupported";
      }).dotfiles.features.sessionGui.session;

  generated = config: "${config.xdg.configFile.niri.source}/config.kdl";
  # The Shell's keys by session item name. A case lists in shellOff the items
  # its Host turned off.
  shellBinds = {
    noctalia-launcher = ''Mod+Space repeat=false { spawn "noctalia" "msg" "panel-toggle" "launcher"; }'';
    noctalia-clipboard = ''Mod+C repeat=false { spawn "noctalia" "msg" "panel-toggle" "clipboard"; }'';
    noctalia-session = ''Mod+Escape repeat=false { spawn "noctalia" "msg" "panel-toggle" "session"; }'';
    noctalia-notification-clear = ''Mod+N { spawn "noctalia" "msg" "notification-clear-active"; }'';
    noctalia-volume-up = ''XF86AudioRaiseVolume allow-when-locked=true { spawn "noctalia" "msg" "volume-up"; }'';
    noctalia-volume-down = ''XF86AudioLowerVolume allow-when-locked=true { spawn "noctalia" "msg" "volume-down"; }'';
    noctalia-mic-volume-up = ''Shift+XF86AudioRaiseVolume allow-when-locked=true { spawn "noctalia" "msg" "mic-volume-up"; }'';
    noctalia-mic-volume-down = ''Shift+XF86AudioLowerVolume allow-when-locked=true { spawn "noctalia" "msg" "mic-volume-down"; }'';
    noctalia-brightness-up = ''XF86MonBrightnessUp allow-when-locked=true { spawn "noctalia" "msg" "brightness-up"; }'';
    noctalia-brightness-down = ''XF86MonBrightnessDown allow-when-locked=true { spawn "noctalia" "msg" "brightness-down"; }'';
  };
  valid = config: lib.all (item: item.assertion) config.assertions;
  evaluationCases = [
    (lib.assertMsg (valid disabled) "disabled feature: Home Manager assertions failed")
    (lib.assertMsg (
      !disabled.dotfiles.programs.niri.enable && !(disabled.xdg.configFile ? niri)
    ) "disabled feature unexpectedly configures Niri")
    (lib.assertMsg (
      feature.dotfiles.programs.niri.enable && feature.xdg.configFile ? niri
    ) "sessionGui failed to provide Niri user configuration")
    (lib.assertMsg (lib.all (program: !feature.dotfiles.programs.${program}.enable) [
      "fcitx5"
      "ironbar"
      "libskk"
      "omniwm"
    ]) "sessionGui unexpectedly requires independent input method or panel Programs")
    (lib.assertMsg (
      !(lib.elem (toString pkgs.xwayland-satellite) (map toString feature.home.packages))
    ) "sessionGui unexpectedly owns Xwayland Satellite installation")
    (lib.assertMsg (
      feature.dotfiles.features.sessionGui.session == "niri"
    ) "sessionGui did not select its Niri default")
    (lib.assertMsg (
      !(builtins.tryEval (valid blockedNiri)).success
    ) "sessionGui accepted an effectively disabled Niri Program")
    (lib.assertMsg (
      !(builtins.tryEval (valid duplicateKey)).success
    ) "Niri accepted two binds for one key")
    (lib.assertMsg (!unsupportedSession.success) "sessionGui accepted an unsupported session")
    (lib.assertMsg (valid sharedPrograms) "disabled sessionGui blocks independently enabled Programs")
    (lib.assertMsg (
      sharedPrograms.dotfiles.programs.niri.enable
      && sharedPrograms.programs.noctalia.enable
      && sharedPrograms.xdg.configFile ? ironbar
      && sharedPrograms.xdg.configFile ? libskk
      && sharedPrograms.xdg.configFile ? "omniwm/settings.toml"
      && lib.elem (toString pkgs.hello) (map toString sharedPrograms.home.packages)
    ) "disabled sessionGui lost another consumer's Program configuration")
    (lib.assertMsg (
      systemdShell.systemd.user.services ? noctalia
    ) "systemd Shell test did not activate the upstream autostart service")
  ]
  ++ map (
    case:
    lib.assertMsg (
      !(builtins.tryEval (valid case.config)).success
    ) "${case.name}: Niri accepted disabled configuration deployment"
  ) blockedDeployments
  ++ map (
    case:
    lib.assertMsg (
      valid case.config
      && case.config.home.file."/home/session-gui-test/custom-config/niri".enable
      && case.config.home.file."/home/session-gui-test/custom-config/niri".source == customNiriSource
    ) "${case.name}: Niri rejected valid deployment customization"
  ) customDeployments;
  artifactCases = [
    {
      name = "independent Niri without Shell";
      config = independentNiri;
      shell = false;
      startup = false;
      terminal = false;
    }
    {
      name = "Session feature without Shell";
      config = feature;
      shell = false;
      startup = false;
      terminal = false;
    }
    {
      # The Terminal Feature is off unless a case enables it.
      name = "Shell feature without Terminal";
      config = shellFeature;
      shell = true;
      startup = true;
      terminal = false;
    }
    {
      name = "Shell feature respects an effective Program disable";
      config = overriddenShellFeature;
      shell = false;
      startup = false;
      terminal = false;
    }
    {
      name = "shared Shell Program without the Feature";
      config = directShell;
      shell = false;
      startup = false;
      terminal = false;
    }
    {
      name = "systemd Shell startup";
      config = systemdShell;
      shell = true;
      startup = false;
      terminal = false;
    }
    {
      name = "one Shell key turned off";
      config = shellItemOptOut;
      shell = true;
      shellOff = [ "noctalia-clipboard" ];
      startup = true;
      terminal = false;
    }
    {
      name = "startup opt-out retains IPC";
      config = disabledStartup;
      shell = true;
      startup = false;
      terminal = false;
    }
    {
      name = "Terminal remains independent without Shell";
      config = terminal;
      shell = false;
      startup = false;
      terminal = true;
    }
    {
      name = "Shell and Terminal together";
      config = shellWithTerminal;
      shell = true;
      startup = true;
      terminal = true;
    }
    {
      name = "Terminal startup opt-out keeps the other Terminal items";
      config = terminalStartupOptOut;
      shell = false;
      startup = false;
      # null skips the all-or-nothing Terminal lines below.
      terminal = null;
      present = [
        "Open a Terminal"
        ''match app-id="^Alacritty$"''
      ];
      absent = [ ''spawn-at-startup "sh" "-lc"'' ];
    }
    {
      name = "Terminal items turned off one by one";
      config = terminalOptOut;
      shell = false;
      startup = false;
      terminal = false;
    }
    {
      name = "Host rebinds the Terminal key";
      config = terminalRebound;
      shell = false;
      startup = false;
      terminal = true;
      once = [ ''Mod+Return hotkey-overlay-title="Open a Terminal"'' ];
      absent = [ "Mod+T hotkey-overlay-title" ];
    }
    {
      name = "items from any module";
      config = rendered;
      shell = false;
      startup = false;
      terminal = false;
      once = [
        ''spawn-at-startup "test-app" "--title" "a \"b\" c\\d"''
        ''Mod+Shift+X hotkey-overlay-title="Run \"X\"" repeat=false allow-when-locked=true { spawn "test-app" "x y"; }''
        ''Mod+Shift+Y { spawn "test-app"; }''
        ''match app-id="^a\\.b\\+c$"''
        "open-floating false"
        "default-column-width { proportion 0.45; }"
      ];
      absent = [
        "never-started"
        "never-bound"
      ];
    }
  ];
  artifactCheck =
    case:
    assert lib.assertMsg (valid case.config) "${case.name}: Home Manager assertion failed";
    ''
      echo ${lib.escapeShellArg case.name}
      config=${lib.escapeShellArg (generated case.config)}
      # Niri parses the whole file, so the drawn items are valid KDL and bind no
      # key twice.
      niri validate -c "$config"
      ${lib.concatMapStrings (line: "once ${lib.escapeShellArg line}\n") (case.once or [ ])}
      ${lib.concatMapStrings (line: "present ${lib.escapeShellArg line}\n") (case.present or [ ])}
      ${lib.concatMapStrings (line: "absent ${lib.escapeShellArg line}\n") (case.absent or [ ])}
      ${if case.startup then "once" else "absent"} 'spawn-at-startup "noctalia"'
      ${if case.shell then "present" else "absent"} 'spawn "noctalia" "msg"'
      ${lib.optionalString case.shell (
        lib.concatStrings (
          lib.mapAttrsToList (
            name: line:
            "${
              if lib.elem name (case.shellOff or [ ]) then "absent" else "present"
            } ${lib.escapeShellArg line}\n"
          ) shellBinds
        )
      )}
      ${lib.optionalString (case.terminal != null) (
        lib.concatMapStrings
          (line: "${if case.terminal then "present" else "absent"} ${lib.escapeShellArg line}\n")
          [
            "Open a Terminal"
            "dotfiles.terminal.tiled"
            ''spawn-at-startup "sh" "-lc"''
            ''match app-id="^Alacritty$"''
          ]
      )}
      if grep -Eq '@[A-Za-z]+@' "$config"; then
        echo "Unreplaced placeholder in the Niri configuration" >&2
        exit 1
      fi
    '';
in
assert lib.all (result: result) evaluationCases;
pkgs.runCommandLocal "session-gui-home-test" { nativeBuildInputs = [ pkgs.niri ]; } ''
  export HOME="$TMPDIR"
  once() {
    present "$1"
    test "$(grep -Fc -- "$1" "$config")" -eq 1
  }
  present() {
    if ! grep -Fq -- "$1" "$config"; then
      echo "Missing expected Niri configuration: $1" >&2
      exit 1
    fi
  }
  absent() {
    if grep -Fq -- "$1" "$config"; then
      echo "Unexpected Niri configuration: $1" >&2
      exit 1
    fi
  }
  ${lib.concatMapStringsSep "\n" artifactCheck artifactCases}
  touch "$out"
''
