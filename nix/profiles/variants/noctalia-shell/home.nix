{
  config,
  lib,
  ...
}:
{
  dotfiles.features.noctaliaShell = {
    enable = lib.mkDefault (config.dotfiles.runtime.session == "gui");
    ddc.enable = lib.mkDefault true;
  };
}
