{
  account ? { },
  config,
  lib,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
  sshAccount = account.ssh or { };
in
mkProgram {
  inherit config;
  name = "ssh";
  description = "the repository-managed OpenSSH client configuration";
  implementation = {
    programs.ssh = {
      enable = true;
      enableDefaultConfig = false;
      includes = sshAccount.includes or [ ];
      settings = sshAccount.settings or { };
    };
  };
}
