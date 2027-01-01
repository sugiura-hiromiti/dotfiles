# text の入力欄の focus に合わせて command を動かす、Fcitx5 の add-on。
{
  config,
  pkgs,
  fcitx-virtualkeyboard-adapter,
  ...
}:
let
  cfg = config.dotfiles.programs.fcitx-virtualkeyboard-adapter;
in
{
  i18n.inputMethod.fcitx5 = {
    addons = [
      (fcitx-virtualkeyboard-adapter.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs
        (old: {
          # 選ばれている input method に関係なく、focus に合わせる。
          postPatch = (old.postPatch or "") + ''
            substituteInPlace src/VirtualKeyboardAdapter.hpp \
              --replace-fail 'EventType::InputContextInputMethodActivated' 'EventType::InputContextFocusIn' \
              --replace-fail 'EventType::InputContextInputMethodDeactivated' 'EventType::InputContextFocusOut'
          '';
        })
      )
    ];
    settings.addons.virtualkeyboardadapter.globalSection = {
      ActivateCmd = ''"${cfg.activateCommand}"'';
      DeactivateCmd = ''"${cfg.deactivateCommand}"'';
    };
  };
}
