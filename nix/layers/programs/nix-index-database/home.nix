# command から package を探す nix-index の、build 済みの database。それを
# 使う comma は、nixpkgs の command を、入れずに実行する。
{ nix-index-database, ... }:
{
  layers.programs.nix-index-database.home = {
    imports = [ nix-index-database.homeModules.default ];

    programs.nix-index-database.comma.enable = true;
  };
}
