# The NixOS part of osk: the virtual keyboard adapter of fcitx5, from the
# fcitx-virtualkeyboard-adapter input, shows wvkbd when a text input gets the
# focus, unless a keyboard is attached over USB or Bluetooth, and hides it
# when the focus leaves. It signals the service with the commands of wvkbd.
{ config, fcitx-virtualkeyboard-adapter, ... }:
let
  inherit (config.layers.programs.wvkbd.values) signals;
in
{
  layers.features.osk.nixos =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (signals pkgs) show hide;
      autoShow = pkgs.writeShellApplication {
        name = "osk-auto-show";
        text = ''
          # Match properties within one device record; built-in keyboards do not suppress OSK.
          if ${pkgs.systemd}/bin/udevadm info --export-db --subsystem-match=input --no-pager |
            ${pkgs.gawk}/bin/awk '
              BEGIN { RS = "" }
              /(^|\n)E: ID_INPUT_KEYBOARD=1(\n|$)/ &&
              /(^|\n)E: ID_BUS=(usb|bluetooth)(\n|$)/ &&
              !/(^|\n)E: ID_INTEGRATION=internal(\n|$)/ { found = 1 }
              END { exit !found }
            '; then
            exit 0
          fi

          # Keep OSK available if the device query fails.
          exec ${show}
        '';
      };
      focusAdapter =
        fcitx-virtualkeyboard-adapter.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs
          (old: {
            # Visibility follows text input focus, independently of the selected input method.
            postPatch = (old.postPatch or "") + ''
              substituteInPlace src/VirtualKeyboardAdapter.hpp \
                --replace-fail 'EventType::InputContextInputMethodActivated' 'EventType::InputContextFocusIn' \
                --replace-fail 'EventType::InputContextInputMethodDeactivated' 'EventType::InputContextFocusOut'
            '';
          });
    in
    {
      config = lib.mkIf config.dotfiles.features.osk.active {
        dotfiles.base.input-method.addons.virtualkeyboardadapter = {
          package = focusAdapter;
          globalSection = {
            ActivateCmd = ''"${lib.getExe autoShow}"'';
            DeactivateCmd = ''"${hide}"'';
          };
        };
      };
    };
}
