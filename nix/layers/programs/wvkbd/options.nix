# keyboard を出し入れする command。
{
  lib,
  pkgs,
  layers,
  ...
}:
let
  inherit (layers.programs.wvkbd.values.signals pkgs) show hide;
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
  command =
    default: description:
    lib.mkOption {
      type = lib.types.str;
      readOnly = true;
      inherit default description;
    };
in
{
  onFocus = command (lib.getExe autoShow) "focus が当たったときに、外付けの keyboard がなければ出す command。";
  onBlur = command hide "focus が外れたときに、隠す command。";
  toggle = command "osk-toggle" "出ていれば隠し、隠れていれば出す command。PATH にある。";
}
