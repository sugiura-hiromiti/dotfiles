# 画面の keyboard。文字の入力欄に触れると出し、bar の button でも出し入れする。
{ config, ... }:
{
  programs = {
    noctalia.settings = {
      bar.main.start = [ "osk" ];
      widget.osk = {
        type = "custom_button";
        glyph = "keyboard";
        tooltip = "画面の keyboard を出す・隠す";
        actions.left = "exec ${config.programs.wvkbd.toggle}";
      };
    };
    fcitx-virtualkeyboard-adapter = {
      activateCommand = config.programs.wvkbd.onFocus;
      deactivateCommand = config.programs.wvkbd.onBlur;
    };
  };
}
