{ library, ... }:
let
  # 内蔵の display の output。
  display = "eDP-1";
  person = library.people.sugiura-hiromiti;
in
{
  programs = {
    git.person = { inherit (person) name email; };
    iio-niri = {
      monitor = display;
      pollingSensorName = "accel_3d";
    };
    niri.absoluteInputOutput = display;
    noctalia.settings.bar.main.monitor.${display} = {
      auto_hide = false;
      smart_auto_hide = false;
    };
    ssh = { inherit (person.ssh) includes settings; };
  };
}
