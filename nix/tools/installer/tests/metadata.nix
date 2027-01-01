# installer が構成について読むもの（`metadata.nix`）と、installer が断る構成。
{
  lib,
  library,
  pkgs,
  fixture,
}:
let
  metadataOf =
    extra:
    import ../metadata.nix {
      inherit lib library;
      inherit (fixture) report;
      configuration = lib.nixosSystem {
        inherit (fixture) system;
        modules = fixture.modules ++ [ extra ];
      };
    };
  rejects = extra: !(builtins.tryEval (builtins.deepSeq (metadataOf extra) true)).success;
in
assert
  metadataOf { } == {
    primaryUser = {
      name = "operator";
      uid = 1441;
      gid = 1442;
      hashedPasswordFile = "/persist/etc/dotfiles/password-operator.hash";
    };
    networkManagerEnabled = false;
    boot = { inherit (fixture) efiArch; };
    preservation.backingPath = "/persist/srv/operator/dotfiles";
  };
assert (metadataOf { networking.networkmanager.enable = true; }).networkManagerEnabled;
assert rejects { users.mutableUsers = lib.mkForce true; };
assert rejects { users.users.operator.home = lib.mkForce "/srv/../operator"; };
assert rejects { users.users.operator.home = lib.mkForce "/"; };
assert rejects { users.users.operator.home = lib.mkForce "/root"; };
assert rejects { users.users.operator.uid = lib.mkForce 0; };
assert rejects { users.groups.operators.gid = lib.mkForce (-1); };
assert rejects { users.users.operator.extraGroups = lib.mkForce [ ]; };
assert rejects { security.sudo.enable = lib.mkForce false; };
assert rejects { boot.loader.efi.canTouchEfiVariables = lib.mkForce true; };
assert rejects { users.users.operator.hashedPasswordFile = lib.mkForce "/wrong"; };
assert rejects { preservation.preserveAt."/persist".users.operator.directories = lib.mkForce [ ]; };
assert rejects { hardware.facter.reportPath = lib.mkForce (builtins.toFile "facter.json" "{}"); };
pkgs.runCommandLocal "installer-metadata-test" { } ''touch "$out"''
