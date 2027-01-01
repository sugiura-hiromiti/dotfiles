{
  layers = {
    programs = {
      kdeconnect = {
        nixos =
          { pkgs, ... }:
          {
            programs = {
              kdeconnect = {
                # すまほをぺんたぶ化する統合もまとめて入るためここで有効化している
                enable = true;
                package = null;
              };
            };
            services = {
              udev = {
                # ペンタブ化は、`/dev/uinput` に仮想の機器を作る。上流の
                # module は、それを group `uinput` にしか開かない。KDE Connect が
                # 同梱する rule で、login 中の user にも開く。
                packages = [ pkgs.kdePackages.kdeconnect-kde ];
              };
            };
          };
      };
    };
  };
}
