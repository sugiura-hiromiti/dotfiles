# directory をたどって検索する ripgrep。pattern が小文字だけなら、
# 大文字と小文字を区別しない。隠し file と、symbolic link の先も検索する。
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
