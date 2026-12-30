# Fcitx5 の add-on が、text の入力欄に focus が当たると wvkbd を出し、
# focus が外れると隠す。USB か Bluetooth の keyboard がつながっている間は、
# 出さない。
{ config, fcitx-virtualkeyboard-adapter, ... }:
let
  inherit (config.layers.programs.wvkbd.values) signals;
in
{
  layers.features.osk.nixos =
    {
      lib,
      pkgs,
      ...
    }:
    let
      inherit (signals pkgs) show hide;
      autoShow = pkgs.writeShellApplication {
        name = "osk-auto-show";
        text = ''
          # 条件は、1 つの機器の記録の中で比べる。内蔵の keyboard は数えない。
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

          # 機器を調べられなかったときも、出す。
          exec ${show}
        '';
      };
      focusAdapter =
        fcitx-virtualkeyboard-adapter.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs
          (old: {
            # 選ばれている input method に関係なく、focus に合わせる。
            postPatch = (old.postPatch or "") + ''
              substituteInPlace src/VirtualKeyboardAdapter.hpp \
                --replace-fail 'EventType::InputContextInputMethodActivated' 'EventType::InputContextFocusIn' \
                --replace-fail 'EventType::InputContextInputMethodDeactivated' 'EventType::InputContextFocusOut'
            '';
          });
    in
    {
      dotfiles.base.input-method.addons.virtualkeyboardadapter = {
        package = focusAdapter;
        globalSection = {
          ActivateCmd = ''"${lib.getExe autoShow}"'';
          DeactivateCmd = ''"${hide}"'';
        };
      };
    };
}
