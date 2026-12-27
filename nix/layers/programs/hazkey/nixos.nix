# fcitx5 の日本語の input method の Hazkey。nix-hazkey の input から取り、
# ほかの input method より前に並べる。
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
