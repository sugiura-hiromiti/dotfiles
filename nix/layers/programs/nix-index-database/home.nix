# nix-index with the prebuilt database of the nix-index-database input, and
# comma, which runs a command of nixpkgs without installing it.
{ nix-index-database, ... }:
{
  layers.programs.nix-index-database.home =
    { config, lib, ... }:
    {
      imports = [ nix-index-database.homeModules.default ];

      config = lib.mkIf config.dotfiles.programs.nix-index-database.active {
        programs.nix-index-database.comma.enable = true;
      };
    };
}
