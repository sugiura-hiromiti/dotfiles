# The Feature session-gui: the graphical session. NixOS provides the selected
# session, with a login greeter, and Home configures it for the user. Both
# request the Program of the session.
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
