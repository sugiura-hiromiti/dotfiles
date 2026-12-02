{
  lib,
  pkgs,
  home-manager,
  catppuccin,
}:
let
  # The Fixture enables Terminal with the Kitty Provider by default.
  evaluate = import ./desktop-integration-fixture.nix {
    inherit
      lib
      pkgs
      home-manager
      catppuccin
      ;
  } { };
  failures =
    config: map (entry: entry.message) (lib.filter (entry: !entry.assertion) config.assertions);

  selected = evaluate { };
  # Terminal only requests its Provider's Program by default, so a Host's
  # normal-priority false wins and is reported instead of conflicting.
  hostDisabled = evaluate { dotfiles.programs.kitty.enable = false; };
  disabled = evaluate { dotfiles.features.terminal.enable = false; };
in
assert lib.assertMsg (
  failures selected == [ ] && selected.dotfiles.programs.kitty.enable
) "the selected Terminal Provider must request its Program";
assert lib.assertMsg (
  !hostDisabled.dotfiles.programs.kitty.enable
  && lib.any (
    message:
    lib.hasInfix ''dotfiles.features.terminal.provider = "kitty"'' message
    && lib.hasInfix "dotfiles.programs.kitty.enable" message
  ) (failures hostDisabled)
) "the Host's false must win over the Terminal request and be reported";
assert lib.assertMsg (
  failures disabled == [ ] && !disabled.dotfiles.programs.kitty.enable
) "a disabled Terminal must not request its Provider's Program";
pkgs.runCommandLocal "terminal-home-test" { } ''touch "$out"''
