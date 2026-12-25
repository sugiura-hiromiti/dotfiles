# Hazkey, the Japanese input method of fcitx5, from the nix-hazkey input,
# before the other input methods.
{ nix-hazkey, ... }:
{
  layers.programs.hazkey.nixos =
    { config, lib, ... }:
    {
      imports = [ nix-hazkey.nixosModules.hazkey ];

      config = lib.mkIf config.dotfiles.programs.hazkey.active {
        services.hazkey.enable = true;
        dotfiles.base.input-method.inputMethods = lib.mkBefore [ "hazkey" ];
      };
    };
}
