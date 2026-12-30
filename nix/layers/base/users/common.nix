# どの構成の表にも、自分の account（`identity.account`）がある。
# user に要る欄は、`nixos.nix` と `darwin.nix` が表に足す。
{
  layers.base.users.common =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      options.dotfiles.base.users.accounts = lib.mkOption {
        type = lib.types.attrsOf (
          lib.types.submodule (
            { name, ... }:
            {
              options.homeDirectory = lib.mkOption {
                type = lib.types.str;
                default = if pkgs.stdenv.hostPlatform.isDarwin then "/Users/${name}" else "/home/${name}";
                defaultText = lib.literalMD "Darwin では `/Users/<name>`、Linux では `/home/<name>`";
                description = "account の home directory。";
              };
            }
          )
        );
        default = { };
        description = "Host の account。名前で引く。";
      };

      config.dotfiles.base.users.accounts.${config.dotfiles.base.identity.account} = { };
    };
}
