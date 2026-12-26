{
  layers.base.users.darwin =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.base.users;
    in
    {
      options.dotfiles.base.users = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Whether to manage the Darwin user of each account.";
        };

        # What a Darwin user has beside the options of `common.nix`.
        accounts = lib.mkOption {
          type = lib.types.attrsOf (
            lib.types.submodule {
              options.uid = lib.mkOption {
                type = lib.types.int;
                description = "UID of the Darwin user.";
              };
            }
          );
        };

        shell = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = "Login shell of the Darwin users. Null derives a Nushell path from the home directory of each.";
        };
      };

      config = lib.mkIf cfg.enable {
        users = {
          knownUsers = lib.attrNames cfg.accounts;
          users = lib.mapAttrs (_: account: {
            inherit (account) uid;
            home = lib.mkDefault account.homeDirectory;
            shell = lib.mkDefault (
              if cfg.shell != null then cfg.shell else "${account.homeDirectory}/.nix-profile/bin/nu"
            );
          }) cfg.accounts;
        };
      };
    };
}
