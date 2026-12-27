# Cargo の設定。package は入れない。Cargo は、Git のリポジトリを `git` の
# command で取ってくる。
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
