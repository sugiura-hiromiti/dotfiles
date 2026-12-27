# nix-index と、nix-index-database の input にある build 済みの database。
# nixpkgs の command を、入れずに実行する comma も使えるようにする。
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
