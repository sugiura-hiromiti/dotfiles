# ripgrep, the recursive search, case-insensitive for lowercase patterns, and
# through hidden files and symbolic links.
{
  layers.programs.ripgrep.home =
    { config, lib, ... }:
    {
      config = lib.mkIf config.dotfiles.programs.ripgrep.active {
        programs.ripgrep = {
          enable = true;
          arguments = [
            "--smart-case"
            "-."
            "-L"
          ];
        };
      };
    };
}
