{
  layers.features.session-gui.common =
    { lib, ... }:
    {
      options.dotfiles.features.session-gui.session = lib.mkOption {
        type = lib.types.enum [ "niri" ];
        default = "niri";
        description = "使う GUI の session。NixOS が用意し、Home が利用者のために設定する。";
      };
    };
}
