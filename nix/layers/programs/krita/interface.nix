# nixpkgs が build するのは、Linux 用だけ。Darwin では、`darwin.nix` が
# Homebrew の cask で入れる。
{
  layers.programs.krita.interface = {
    gui = true;
    platforms = [ "linux" ];
  };
}
