# The Terminal of the Feature terminal, which a Host selects in every
# configuration.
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
