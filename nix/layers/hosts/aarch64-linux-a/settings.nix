{ identity, library, ... }:
let
  person = library.people.sugiura-hiromiti;
in
{
  programs = {
    git.person = { inherit (person) name email; };
    # 機器の報告からは決められない。QEMU のものも、仮想化を `parallels` と
    # 報告している。
    qemu-guest.enable = identity.deployment == "qemu";
    ssh = { inherit (person.ssh) includes settings; };
  };
}
