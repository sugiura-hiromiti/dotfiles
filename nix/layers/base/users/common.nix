# Host の account の、名前で引く表。どの構成も、自分の account
# （`identity.account`）と、その home directory を知っている。
# home directory が platform のいつもの場所でなければ、Host が書く。
# system は、さらに、表のどの account についても user を作る。
# user に要る事実の欄は、`nixos.nix` と `darwin.nix` が表に足す。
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
                defaultText = lib.literalMD "`/Users/<name>` on Darwin, `/home/<name>` on Linux";
                description = "Home directory of the account.";
              };
            }
          )
        );
        default = { };
        description = "The accounts of the Host.";
      };

      config.dotfiles.base.users.accounts.${config.dotfiles.base.identity.account} = { };
    };
}
