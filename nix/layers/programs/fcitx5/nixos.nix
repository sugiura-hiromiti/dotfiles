# 入力 method の枠組みの Fcitx5。add-on は、上流の `i18n.inputMethod.fcitx5` に足す。
{
  pkgs,
  config,
  lib,
  ...
}:
let
  inherit (config.dotfiles.programs.fcitx5) inputMethods;
in
{
  catppuccin.fcitx5 = {
    accent = "yellow";
    enableRounded = true;
  };
  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";
    fcitx5 = {
      waylandFrontend = true;
      addons = [ pkgs.fcitx5-gtk ];
      # Fcitx5 の既定と違う値だけを書く。
      settings = {
        addons = {
          # theme は、上の `catppuccin.fcitx5` が決める。
          classicui.globalSection = {
            "Vertical Candidate List" = true;
            Font = "\"Monospace 10\"";
            MenuFont = "\"Monospace 10\"";
            TrayFont = "\"Monospace Oblique 10\"";
            UseAccentColor = false;
          };
          clipboard.globalSection = {
            TriggerKey = "";
            "Number of entries" = 3;
          };
          keyboard = {
            globalSection = {
              "Hint Trigger" = "";
              "One Time Hint Trigger" = "";
              UseNewComposeBehavior = false;
            };
            sections = {
              PrevCandidate."0" = "Up";
              NextCandidate."0" = "Down";
            };
          };
        };
        inputMethod = {
          GroupOrder = {
            "0" = "Default";
          };
          "Groups/0" = {
            Name = "Default";
            "Default Layout" = "us";
            DefaultIM = lib.head (inputMethods ++ [ "keyboard-us" ]);
          };
          "Groups/0/Items/0" = {
            Name = "keyboard-us";
          };
        }
        // lib.listToAttrs (
          lib.imap1 (
            index: name: lib.nameValuePair "Groups/0/Items/${toString index}" { Name = name; }
          ) inputMethods
        );
        globalOptions = {
          Hotkey = {
            ActivateKeys = "";
            DeactivateKeys = "";
            AltTriggerKeys = "";
            EnumerateGroupForwardKeys = "";
            EnumerateGroupBackwardKeys = "";
          };
          "Hotkey/TriggerKeys"."0" = "Control+space";
          "Hotkey/PrevPage"."0" = "Page_Up";
          "Hotkey/NextPage"."0" = "Next";
          "Hotkey/PrevCandidate"."0" = "Up";
          "Hotkey/NextCandidate"."0" = "Down";
          Behavior = {
            ActiveByDefault = true;
            ShareInputState = "All";
            showInputMethodInformationWhenFocusIn = true;
          };
        };
      };
    };
  };
}
