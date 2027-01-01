# OpenSSH の client。
{
  config,
  ...
}:
let
  cfg = config.dotfiles.programs.ssh;
in
{
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    inherit (cfg) includes settings;
  };
}
