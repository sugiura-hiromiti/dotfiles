# Noctalia を起動する command と、動いている Noctalia に IPC で届く command。
# Feature の desktop-shell が読む。
{
  layers.programs.noctalia.values.commands =
    let
      message =
        arguments:
        [
          "noctalia"
          "msg"
        ]
        ++ arguments;
      toggle =
        panel:
        message [
          "panel-toggle"
          panel
        ];
    in
    {
      start = [ "noctalia" ];
      toggleLauncher = toggle "launcher";
      toggleClipboard = toggle "clipboard";
      toggleSession = toggle "session";
      clearActiveNotifications = message [ "notification-clear-active" ];
      volumeUp = message [ "volume-up" ];
      volumeDown = message [ "volume-down" ];
      micVolumeUp = message [ "mic-volume-up" ];
      micVolumeDown = message [ "mic-volume-down" ];
      brightnessUp = message [ "brightness-up" ];
      brightnessDown = message [ "brightness-down" ];
    };
}
