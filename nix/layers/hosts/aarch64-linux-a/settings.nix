{ identity, library, ... }:
let
  person = library.people.sugiura-hiromiti;
in
{
  programs = {
    git.person = { inherit (person) name email; };
    # 仮想機械の画面。
    niri.settings._children = [
      {
        output = {
          _args = [ "Virtual-1" ];
          mode = "3840x2160";
          scale = 1.0;
          transform = "normal";
          position._props = {
            x = 0;
            y = 0;
          };
          backdrop-color = "#1f1e33";
        };
      }
    ];
    # 機器の報告からは決められない。QEMU のものも、仮想化を `parallels` と
    # 報告している。
    qemu-guest.enable = identity.deployment == "qemu";
    ssh = { inherit (person.ssh) includes settings; };
  };
}
