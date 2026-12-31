{
  layers.base.users.darwin =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.base.users;
    in
    {
      options.dotfiles.base.users = {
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
      };

      config.users = {
        knownUsers = lib.attrNames cfg.accounts;
        users = lib.mapAttrs (_: account: {
          inherit (account) uid;
          home = lib.mkDefault account.homeDirectory;
          shell = lib.mkDefault "${account.homeDirectory}/.nix-profile/bin/nu";
        }) cfg.accounts;
      };
    };
}
