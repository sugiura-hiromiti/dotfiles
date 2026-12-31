{
  layers.base.power.darwin =
    { lib, ... }:
    {
      # network からの access で sleep から戻る（`pmset womp`）。
      networking.wakeOnLan.enable = lib.mkDefault true;

      # nix-darwin には Power Nap の option がない。nix-darwin が実行する
      # activation script も、決まった名前のものだけ。
      system.activationScripts.postActivation.text = ''
        /usr/bin/pmset -a powernap 1
      '';
    };
}
