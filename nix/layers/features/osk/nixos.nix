# osk の NixOS の部分。fcitx-virtualkeyboard-adapter の input にある、
# fcitx5 の virtual keyboard の adapter が、text の入力欄に focus が当たると
# wvkbd を出し、focus が外れると隠す。USB か Bluetooth で
# keyboard がつながっている間は、出さない。wvkbd の service には、
# Program の wvkbd にある command で signal を送る。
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
            # 選ばれている input method に関係なく、text の入力欄の focus に
            # 合わせて、出したり隠したりする。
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
