# Krita には、GUI の session が要る。Home の部分は、Krita を nixpkgs から
# 入れる。nixpkgs が build するのは、Linux 用だけ。Darwin では、
# 代わりに `darwin.nix` が Homebrew の cask で入れる。
{
  layers.programs.krita.interface = {
    gui = true;
    platforms = [ "linux" ];
  };
}
