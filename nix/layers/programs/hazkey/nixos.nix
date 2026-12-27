# fcitx5 の日本語の input method の Hazkey。nix-hazkey の input から取り、
# ほかの input method より前に並べる。
{ nix-hazkey, ... }:
{
  layers.programs.hazkey.nixos =
    { lib, ... }:
    {
      imports = [ nix-hazkey.nixosModules.hazkey ];

      services.hazkey.enable = true;
      dotfiles.base.input-method.inputMethods = lib.mkBefore [ "hazkey" ];
    };
}
