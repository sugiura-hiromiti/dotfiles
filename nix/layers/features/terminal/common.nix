# Feature の terminal が使う terminal。Host が、どの構成にも共通に選ぶ。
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
        description = "Terminal that the Feature requests and opens in the session, and that installs itself while it is active.";
      };
    };
}
