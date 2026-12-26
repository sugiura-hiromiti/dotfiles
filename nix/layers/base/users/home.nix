# The person who uses an account, whom a Home names in what the person signs,
# such as the commits of Git.
{
  layers.base.users.home =
    { lib, ... }:
    {
      # What the Home of an account reads beside the options of `common.nix`.
      options.dotfiles.base.users.accounts = lib.mkOption {
        type = lib.types.attrsOf (
          lib.types.submodule {
            options.person = lib.mkOption {
              type = lib.types.nullOr (
                lib.types.submodule {
                  options = {
                    name = lib.mkOption {
                      type = lib.types.str;
                      description = "Name of the person.";
                    };

                    email = lib.mkOption {
                      type = lib.types.str;
                      description = "E-mail address of the person.";
                    };
                  };
                }
              );
              default = null;
              description = "The person who uses the account. Null names nobody.";
            };
          }
        );
      };
    };
}
