# Feature の session-gui。GUI の session。NixOS の部分は、
# 選ばれた session と、login の greeter を用意し、Home の部分は、
# 利用者のために session を設定する。どちらも、session の Program を要求する。
{
  layers.features.session-gui.common =
    { lib, ... }:
    {
      options.dotfiles.features.session-gui.session = lib.mkOption {
        type = lib.types.enum [ "niri" ];
        default = "niri";
        description = "Graphical session of this Feature. NixOS provides it, and Home configures it for the user.";
      };
    };
}
