# GitHub CLI。
{
  layers.programs.gh.home =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.programs.gh;
    in
    {
      options.dotfiles.programs.gh.gitCredentialHelper = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Git の credential helper に、GitHub CLI を使うかどうか。";
        };

        hosts = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [
            "https://github.com"
            "https://gist.github.com"
          ];
          description = "GitHub CLI を credential helper に使う、接続先。";
        };
      };

      config = {
        programs.gh = {
          enable = true;
          inherit (cfg) gitCredentialHelper;
          settings = {
            git_protocol = "ssh";
            prompt = "enabled";
            color_labels = "enabled";
          };
        };
      };
    };
}
