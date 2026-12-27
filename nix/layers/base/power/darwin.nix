{
  layers.base.power.darwin =
    {
      config,
      lib,
      ...
    }:
    let
      cfg = config.dotfiles.base.power;
    in
    {
      options.dotfiles.base.power.enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Whether to configure baseline macOS power settings.";
      };

      config = lib.mkIf cfg.enable {
        # network からの access で sleep から戻る（`pmset womp`）。
        networking.wakeOnLan.enable = lib.mkDefault true;

        # nix-darwin には Power Nap の option がない。nix-darwin が実行する
        # activation script も、決まった名前のものだけ。
        system.activationScripts.postActivation.text = ''
          /usr/bin/pmset -a powernap 1
        '';
      };
    };
}
