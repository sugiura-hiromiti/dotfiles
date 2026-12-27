# この単位の key の割り当てを助ける関数の集まり。`reaperActions` を受け取る
# 関数で、`reaperActions` は、reaper-flake の input にある上流の module が
# 注入する引数。
{ lib, ... }:
{
  layers.programs.reaper.values.helper =
    reaperActions:
    let
      arrowKeyCodes = {
        Left = 32805;
        Up = 32806;
        Right = 32807;
        Down = 32808;
      };
      shortcutSetToList =
        sections:
        lib.concatLists (
          lib.mapAttrsToList (
            sectionName: shortcuts:
            lib.mapAttrsToList (
              shortcut: value:
              let
                key = lib.last (lib.splitString "+" shortcut);
                binding = reaperActions.shortcut (
                  value
                  // {
                    inherit shortcut;
                    section = reaperActions.sections.${sectionName};
                  }
                );
              in
              if builtins.hasAttr key arrowKeyCodes then
                binding // { keyCode = arrowKeyCodes.${key}; }
              else
                binding
            ) shortcuts
          ) sections
        );
    in
    {
      inherit shortcutSetToList;
    };
}
