{ library, ... }:
let
  person = library.people.sugiura-hiromiti;
in
{
  programs = {
    git.person = { inherit (person) name email; };
    ssh = { inherit (person.ssh) includes settings; };
  };
}
