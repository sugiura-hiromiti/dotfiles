# account を使う本人。Home は、Git の commit のように、
# 本人の名前で残すものに、これを書く。
{
  layers.base.users.home =
    { lib, ... }:
    {
      # account の Home が、`common.nix` の option のほかに読むもの。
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
