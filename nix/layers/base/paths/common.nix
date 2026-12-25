# The locations in the home directory that every target shares: this
# repository, and the directories that Home uses and the NixOS preservation
# keeps. The assembly (`nix/configurations/common.nix`) writes `repository`
# and `downloads`; modules read these options instead of writing
# `~/dotfiles` or the directories under `~/Downloads`.
{
  layers.base.paths.common =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.base.paths;
    in
    {
      options.dotfiles.base.paths = {
        repository = lib.mkOption {
          type = lib.types.str;
          description = "Absolute path of the dotfiles repository: `dotfiles` in the home directory of the configuration's account (on NixOS and nix-darwin, the primary account).";
        };

        downloads = lib.mkOption {
          type = lib.types.str;
          description = "Directory used as the base for personal downloads and local media: `Downloads` in the home directory of the configuration's account (on NixOS and nix-darwin, the primary account).";
        };

        mediaDirectory = lib.mkOption {
          type = lib.types.str;
          default = "${cfg.downloads}/media";
          description = "Directory used as the base for local media assets.";
        };

        workspaceRoot = lib.mkOption {
          type = lib.types.str;
          default = "${cfg.downloads}/awa";
          description = "Root directory for local workspaces and cloned repositories.";
        };
      };
    };
}
