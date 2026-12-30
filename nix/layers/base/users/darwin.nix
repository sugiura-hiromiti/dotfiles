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
          description = "account のそれぞれについて、macOS の user を管理するかどうか。";
        };

        # Darwin の user が、`common.nix` の option のほかに持つもの。
        accounts = lib.mkOption {
          type = lib.types.attrsOf (
            lib.types.submodule {
              options.uid = lib.mkOption {
                type = lib.types.int;
                description = "user の UID。";
              };
            }
          );
        };

        shell = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = "user の login shell。null なら、それぞれの home の Nix の profile にある Nushell。";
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
