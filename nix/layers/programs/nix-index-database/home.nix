# nix-index と、nix-index-database の input にある build 済みの database。
# nixpkgs の command を、入れずに実行する comma も使えるようにする。
{ nix-index-database, ... }:
{
  layers.programs.nix-index-database.home = {
    imports = [ nix-index-database.homeModules.default ];

    programs.nix-index-database.comma.enable = true;
  };
}
