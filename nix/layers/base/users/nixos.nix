{
  layers.base.users.nixos =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.dotfiles.base.users;
    in
    {
      options.dotfiles.base.users = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Whether to make a NixOS user of each account.";
        };

        # What a NixOS user has beside the options of `common.nix`.
        accounts = lib.mkOption {
          type = lib.types.attrsOf (
            lib.types.submodule (
              { name, ... }:
              {
                options = {
                  uid = lib.mkOption {
                    type = lib.types.int;
                    description = "Explicit UID of the NixOS user.";
                  };

                  description = lib.mkOption {
                    type = lib.types.str;
                    default = name;
                    defaultText = lib.literalMD "the name of the account";
                    description = "Description of the NixOS user.";
                  };

                  extraGroups = lib.mkOption {
                    type = lib.types.listOf lib.types.str;
                    default = [ ];
                    description = "Supplementary groups of the NixOS user.";
                  };

                  authorizedKeys = lib.mkOption {
                    type = lib.types.listOf lib.types.str;
                    default = [ ];
                    description = "SSH keys that may sign in as the NixOS user.";
                  };
                };
              }
            )
          );
        };

        shell = lib.mkOption {
          type = lib.types.package;
          default = pkgs.nushell;
          defaultText = "pkgs.nushell";
          description = "Login shell of the NixOS users.";
        };
      };

      config = lib.mkIf cfg.enable {
        users = {
          mutableUsers = false;
          users = lib.mapAttrs (name: account: {
            isNormalUser = true;
            home = account.homeDirectory;
            inherit (account) description extraGroups uid;
            inherit (cfg) shell;
            openssh.authorizedKeys.keys = account.authorizedKeys;
            # The installer asks for the password of the primary account, and
            # writes it there. No other account has a password.
            hashedPasswordFile = lib.mkIf (
              name == config.dotfiles.base.identity.account
            ) "/persist/etc/dotfiles/password-${name}.hash";
          }) cfg.accounts;
        };
        environment = {
          shells = [
            cfg.shell
            "${cfg.shell}${cfg.shell.shellPath}"
          ];
        };
      };
    };
}
