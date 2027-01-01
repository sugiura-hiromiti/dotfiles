# text の入力欄の focus に合わせて command を動かす、Fcitx5 の add-on。
{ fcitx-virtualkeyboard-adapter, ... }:
{
  layers.programs.fcitx-virtualkeyboard-adapter.nixos =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.dotfiles.programs.fcitx-virtualkeyboard-adapter;
    in
    {
      options.dotfiles.programs.fcitx-virtualkeyboard-adapter = {
        activateCommand = lib.mkOption {
          type = lib.types.str;
          description = "focus が当たったときに動かす command。";
        };
        deactivateCommand = lib.mkOption {
          type = lib.types.str;
          description = "focus が外れたときに動かす command。";
        };
      };

      config.dotfiles.base.input-method.addons.virtualkeyboardadapter = {
        package =
          fcitx-virtualkeyboard-adapter.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs
            (old: {
              # 選ばれている input method に関係なく、focus に合わせる。
              postPatch = (old.postPatch or "") + ''
                substituteInPlace src/VirtualKeyboardAdapter.hpp \
                  --replace-fail 'EventType::InputContextInputMethodActivated' 'EventType::InputContextFocusIn' \
                  --replace-fail 'EventType::InputContextInputMethodDeactivated' 'EventType::InputContextFocusOut'
              '';
            });
        globalSection = {
          ActivateCmd = ''"${cfg.activateCommand}"'';
          DeactivateCmd = ''"${cfg.deactivateCommand}"'';
        };
      };
    };
}
