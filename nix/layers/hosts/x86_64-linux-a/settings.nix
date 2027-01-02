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
    niri.settings = {
      _children = [
        {
          output = {
            _args = [ display ];
            scale = 1;
          };
        }
      ];
      # touchscreen と tablet の入力は、内蔵の display に当てる。
      input = {
        touch.map-to-output = display;
        tablet.map-to-output = display;
      };
    };
    noctalia.settings.bar.main.monitor.${display} = {
      auto_hide = false;
      smart_auto_hide = false;
    };
    ssh = { inherit (person.ssh) includes settings; };
  };
}
