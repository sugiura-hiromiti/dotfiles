# The configuration of Cargo, without its package: Cargo fetches Git
# repositories with the `git` command.
{
  layers.programs.cargo.home =
    { config, lib, ... }:
    {
      config = lib.mkIf config.dotfiles.programs.cargo.active {
        programs.cargo = {
          enable = true;
          package = null;
          settings.net.git-fetch-with-cli = true;
        };
      };
    };
}
