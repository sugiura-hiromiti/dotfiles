{
  layers.base.users.darwin =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.base.users;
      accountUsers = cfg.accounts;
      accountUid = name: accountUsers.${name}.uid;
      accountNamesWithUid = lib.filter (name: accountUid name != null) (lib.attrNames accountUsers);
      accountHomeDirectory = name: accountUsers.${name}.homeDirectory;
    in
    {
      options.dotfiles.base.users = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Whether to configure Darwin users from account metadata.";
        };

        accounts = lib.mkOption {
          type = lib.types.attrsOf (
            lib.types.submodule {
              options = {
                uid = lib.mkOption {
                  type = lib.types.int;
                  description = "Darwin user UID.";
                };

                homeDirectory = lib.mkOption {
                  type = lib.types.str;
                  description = "Darwin user home directory.";
                };
              };
            }
          );
          default = { };
          description = "Darwin account metadata used to generate nix-darwin users.";
        };

        shell = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = "Login shell for generated Darwin users. Null derives a Nushell path from each user's home directory.";
        };
      };

      config = lib.mkIf cfg.enable {
        users = {
          knownUsers = accountNamesWithUid;
          users = lib.listToAttrs (
            map (name: {
              inherit name;
              value = {
                uid = accountUid name;
                home = lib.mkDefault (accountHomeDirectory name);
                shell = lib.mkDefault (
                  if cfg.shell != null then cfg.shell else "${accountHomeDirectory name}/.nix-profile/bin/nu"
                );
              };
            }) accountNamesWithUid
          );
        };
      };
    };
}
