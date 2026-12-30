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
          description = "account のそれぞれについて、NixOS の user を作るかどうか。";
        };

        # NixOS の user が、`common.nix` の option のほかに持つもの。
        accounts = lib.mkOption {
          type = lib.types.attrsOf (
            lib.types.submodule (
              { name, ... }:
              {
                options = {
                  uid = lib.mkOption {
                    type = lib.types.int;
                    description = "user の UID。";
                  };

                  description = lib.mkOption {
                    type = lib.types.str;
                    default = name;
                    defaultText = lib.literalMD "account の名前";
                    description = "user の説明。";
                  };

                  extraGroups = lib.mkOption {
                    type = lib.types.listOf lib.types.str;
                    default = [ ];
                    description = "user が、primary group のほかに入る group。";
                  };

                  authorizedKeys = lib.mkOption {
                    type = lib.types.listOf lib.types.str;
                    default = [ ];
                    description = "user として login できる SSH の鍵。";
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
          description = "user の login shell。";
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
            # installer は、primary account の password を尋ね、ここに書く。
            # ほかの account には password がない。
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
