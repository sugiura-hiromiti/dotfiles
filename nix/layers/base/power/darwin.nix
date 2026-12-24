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
        # Wake for network access (`pmset womp`).
        networking.wakeOnLan.enable = lib.mkDefault true;

        # nix-darwin has no option for Power Nap, and it runs only the
        # activation scripts that it names.
        system.activationScripts.postActivation.text = ''
          /usr/bin/pmset -a powernap 1
        '';
      };
    };
}
