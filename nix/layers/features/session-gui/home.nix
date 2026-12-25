{
  layers.features.session-gui.home =
    { config, ... }:
    let
      cfg = config.dotfiles.features.session-gui;
    in
    {
      dotfiles.features.session-gui.requests.${cfg.session} =
        "dotfiles.features.session-gui.session selects it";
    };
}
