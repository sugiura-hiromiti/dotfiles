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
                      description = "本人の名前。";
                    };

                    email = lib.mkOption {
                      type = lib.types.str;
                      description = "本人の mail address。";
                    };
                  };
                }
              );
              default = null;
              description = "account を使う本人。Git の commit のように、本人の名前で残すものに書く。null なら書かない。";
            };
          }
        );
      };
    };
}
