# fd, the finder of files.
{
  layers.programs.fd.home =
    { config, lib, ... }:
    {
      config = lib.mkIf config.dotfiles.programs.fd.active {
        programs.fd.enable = true;
      };
    };
}
