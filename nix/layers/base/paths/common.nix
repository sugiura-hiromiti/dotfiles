# The locations in the home directory that every target shares: this
# repository, the XDG base directories, and the directories that Home uses and
# the NixOS preservation keeps. The home directory is that of the account of
# the configuration, in the table of the base unit `users`, and the other
# locations follow from it here; modules read these options instead of writing
# `~/dotfiles`, `~/.config` or the directories under `~/Downloads`.
{
  layers.base.paths.common =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.base.paths;
      inherit (config.dotfiles.base) identity users;
    in
    {
      options.dotfiles.base.paths = {
        homeDirectory = lib.mkOption {
          type = lib.types.str;
          default = users.accounts.${identity.account}.homeDirectory;
          defaultText = lib.literalMD "the home directory of the account in `dotfiles.base.users.accounts`";
          readOnly = true;
          description = "Home directory of the account of the configuration (in a system, the primary account).";
        };

        repository = lib.mkOption {
          type = lib.types.str;
          default = "${cfg.homeDirectory}/dotfiles";
          description = "Absolute path of the dotfiles repository.";
        };

        downloads = lib.mkOption {
          type = lib.types.str;
          default = "${cfg.homeDirectory}/Downloads";
          description = "Directory used as the base for personal downloads and local media.";
        };

        # The XDG base directories, at the defaults of the XDG Base Directory
        # Specification, and the directory of executables that Home Manager
        # exports with them.
        configHome = lib.mkOption {
          type = lib.types.str;
          default = "${cfg.homeDirectory}/.config";
          description = "Base directory of the configuration files of the account (`XDG_CONFIG_HOME`).";
        };

        dataHome = lib.mkOption {
          type = lib.types.str;
          default = "${cfg.homeDirectory}/.local/share";
          description = "Base directory of the data files of the account (`XDG_DATA_HOME`).";
        };

        stateHome = lib.mkOption {
          type = lib.types.str;
          default = "${cfg.homeDirectory}/.local/state";
          description = "Base directory of the state files of the account (`XDG_STATE_HOME`).";
        };

        cacheHome = lib.mkOption {
          type = lib.types.str;
          default = "${cfg.homeDirectory}/.cache";
          description = "Base directory of the cache files of the account (`XDG_CACHE_HOME`).";
        };

        binHome = lib.mkOption {
          type = lib.types.str;
          default = "${cfg.homeDirectory}/.local/bin";
          description = "Directory of the executables of the account (`XDG_BIN_HOME`).";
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
