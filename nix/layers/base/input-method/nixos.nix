{
  layers.base.input-method.nixos =
    {
      pkgs,
      config,
      lib,
      ...
    }:
    let
      cfg = config.dotfiles.base.input-method;
    in
    {
      options.dotfiles.base.input-method = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = config.dotfiles.base.identity.runtime.session == "gui";
          defaultText = lib.literalExpression ''config.dotfiles.base.identity.runtime.session == "gui"'';
          description = "Whether to configure the Fcitx5 and SKK input method. Defaults to true in a graphical session.";
        };

        addons = lib.mkOption {
          type = lib.types.attrsOf (
            lib.types.submodule {
              options = {
                package = lib.mkOption {
                  type = lib.types.package;
                  description = "Package of the add-on.";
                };
                globalSection = lib.mkOption {
                  type = lib.types.attrsOf lib.types.anything;
                  default = { };
                  description = "Settings of the add-on, as in `i18n.inputMethod.fcitx5.settings.addons.<name>.globalSection`.";
                };
              };
            }
          );
          default = { };
          description = "Fcitx5 add-ons that Features add to the baseline, by the name that Fcitx5 gives them.";
        };

        inputMethods = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          description = ''
            Fcitx5 input methods of the default group after the keyboard, in
            order; the first is the default. The baseline lists SKK, and a Program
            that adds an input method puts it first with `lib.mkBefore`.
          '';
        };
      };

      config = lib.mkIf cfg.enable {
        dotfiles.base.input-method.inputMethods = [ "skk" ];
        i18n.inputMethod = {
          enable = lib.mkDefault true;
          type = lib.mkDefault "fcitx5";
          fcitx5 = {
            waylandFrontend = lib.mkDefault true;
            addons = [
              pkgs.fcitx5-skk
              pkgs.fcitx5-gtk
            ]
            ++ lib.mapAttrsToList (_: addon: addon.package) cfg.addons;
            settings = {
              addons = lib.mapAttrs (_: addon: { inherit (addon) globalSection; }) cfg.addons // {
                classicui.globalSection = {
                  "Vertical Candidate List" = true;
                  WheelForPaging = true;
                  Font = "\"Monospace 10\"";
                  MenuFont = "\"Monospace 10\"";
                  TrayFont = "\"Monospace Oblique 10\"";
                  TrayOutlineColor = "#000000";
                  TrayTextColor = "#ffffff";
                  PreferTextIcon = false;
                  ShowLayoutNameInIcon = true;
                  UseInputMethodLanguageToDisplayText = true;
                  # Use the theme selected by Nix/Catppuccin for this configuration.
                  UseDarkTheme = false;
                  UseAccentColor = false;
                  PerScreenDPI = false;
                  ForceWaylandDPI = 0;
                  EnableFractionalScale = true;
                };
                clipboard.globalSection = {
                  TriggerKey = "";
                  PastePrimaryKey = "";
                  "Number of entries" = 3;
                  IgnorePasswordFromPasswordManager = false;
                  ShowPassword = false;
                  ClearPasswordAfter = 30;
                };
                imselector.globalSection = {
                  TriggerKey = "";
                  TriggerKeyLocal = "";
                  SwitchKey = "";
                  SwitchKeyLocal = "";
                };
                keyboard = {
                  globalSection = {
                    PageSize = 5;
                    EnableEmoji = true;
                    EnableQuickPhraseEmoji = true;
                    "Choose Modifier" = "Alt";
                    EnableHintByDefault = false;
                    "Hint Trigger" = "";
                    "One Time Hint Trigger" = "";
                    UseNewComposeBehavior = false;
                    EnableLongPress = false;
                  };
                  sections = {
                    PrevCandidate."0" = "Up";
                    NextCandidate."0" = "Down";
                    LongPressBlocklist = {
                      "0" = "konsole";
                      "1" = "org.kde.konsole";
                    };
                  };
                };
                mozc.globalSection = {
                  InitialMode = "Hiragana";
                  InputState = "\"Follow Global Configuration\"";
                  Vertical = true;
                  ExpandMode = "\"On Focus\"";
                  PreeditCursorPositionAtBeginning = false;
                  ExpandKey = "Control+Alt+H";
                };
                notifications.globalSection.HiddenNotifications = "";
                skk = {
                  globalSection = {
                    Rule = "custom";
                    PunctuationStyle = "Japanese";
                    InitialInputMode = "Hiragana";
                    PageSize = 10;
                    "Candidate Layout" = "Vertical";
                    EggLikeNewLine = false;
                    ShowAnnotation = true;
                    CandidateChooseKey = "\"Digit (0,1,2,...)\"";
                    NTriggersToShowCandWin = 0;
                  };
                  sections = {
                    CandidatesPageUpKey."0" = "Page_Up";
                    CandidatesPageDownKey."0" = "Next";
                    CursorUp."0" = "Up";
                    CursorDown."0" = "Down";
                  };
                };
                wayland.globalSection."Allow Overriding System XKB Settings" = true;
                waylandim.globalSection = {
                  DetectApplication = true;
                  PreferKeyEvent = true;
                  PersistentVirtualKeyboard = false;
                };
              };
              inputMethod = {
                GroupOrder = {
                  "0" = "Default";
                };
                "Groups/0" = {
                  Name = "Default";
                  "Default Layout" = "us";
                  DefaultIM = builtins.head cfg.inputMethods;
                };
                "Groups/0/Items/0" = {
                  Name = "keyboard-us";
                };
              }
              // lib.listToAttrs (
                lib.imap1 (
                  index: name: lib.nameValuePair "Groups/0/Items/${toString index}" { Name = name; }
                ) cfg.inputMethods
              );
              globalOptions = {
                Hotkey = {
                  EnumerateWithTriggerKeys = true;
                  ActivateKeys = "";
                  DeactivateKeys = "";
                  AltTriggerKeys = "";
                  EnumerateForwardKeys = "";
                  EnumerateBackwardKeys = "";
                  EnumerateSkipFirst = false;
                  EnumerateGroupForwardKeys = "";
                  EnumerateGroupBackwardKeys = "";
                  ModifierOnlyKeyTimeout = 250;
                };
                "Hotkey/TriggerKeys" = {
                  "0" = "Control+space";
                };
                "Hotkey/PrevPage"."0" = "Page_Up";
                "Hotkey/NextPage"."0" = "Next";
                "Hotkey/PrevCandidate"."0" = "Up";
                "Hotkey/NextCandidate"."0" = "Down";
                "Hotkey/TogglePreedit"."0" = "Control+Alt+P";
                Behavior = {
                  ActiveByDefault = true;
                  resetStateWhenFocusIn = "No";
                  ShareInputState = "All";
                  PreeditEnabledByDefault = true;
                  ShowInputMethodInformation = true;
                  showInputMethodInformationWhenFocusIn = true;
                  CompactInputMethodInformation = true;
                  ShowFirstInputMethodInformation = true;
                  DefaultPageSize = 5;
                  OverrideXkbOption = false;
                  CustomXkbOption = "";
                  EnabledAddons = "";
                  DisabledAddons = "";
                  PreloadInputMethod = true;
                  AllowInputMethodForPassword = false;
                  ShowPreeditForPassword = false;
                  AutoSavePeriod = 30;
                };
              };
            };
          };
        };
      };
    };
}
