# The accounts of the Host, by name. Every configuration knows its own account
# (`identity.account`) and its home directory; a Host writes the home directory
# where it is not the usual one of the platform. A system also makes a user of
# each account that the table holds, with the facts that `nixos.nix` and
# `darwin.nix` add to the table.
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
