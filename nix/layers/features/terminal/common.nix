{
  layers.features.terminal.common =
    { lib, ... }:
    {
      options.dotfiles.features.terminal.provider = lib.mkOption {
        type = lib.types.enum [
          "alacritty"
          "kitty"
          "wezterm"
        ];
        description = "使う Terminal Provider。";
      };
    };
}
