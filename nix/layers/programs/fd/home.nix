# file を探す fd。
{
  layers.programs.fd.home =
    { config, lib, ... }:
    {
      config = lib.mkIf config.dotfiles.programs.fd.active {
        programs.fd.enable = true;
      };
    };
}
