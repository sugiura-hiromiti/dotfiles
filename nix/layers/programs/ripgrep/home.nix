# directory をたどって検索する ripgrep。隠し file（`-.`）と、
# symbolic link の先（`-L`）も検索する。
{
  programs.ripgrep = {
    enable = true;
    arguments = [
      "--smart-case"
      "-."
      "-L"
    ];
  };
}
