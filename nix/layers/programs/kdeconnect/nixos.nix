{
  layers = {
    programs = {
      kdeconnect = {
        nixos = {
          programs = {
            kdeconnect = {
              # すまほをぺんたぶ化する統合もまとめて入るためここで有効化している
              enable = true;
              package = null;
            };
          };
        };
      };
    };
  };
}
