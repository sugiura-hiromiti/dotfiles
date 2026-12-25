# The command that xdg-desktop-portal-termfilechooser runs to choose files,
# from the packages of a configuration. It runs the portal's Yazi wrapper in
# the Terminal; `tests/wrapper.nix` runs it with a fake Terminal and Yazi.
#
# - `package`: xdg-desktop-portal-termfilechooser, which has the Yazi wrapper.
# - `fileManager`: the package with `bin/yazi`.
# - `terminal`: the Terminal's `package` and shell-escaped `command`, which
#   runs the argv appended to it and exits after it.
{
  layers.programs.termfilechooser.values.wrapper =
    pkgs:
    {
      package,
      fileManager,
      terminal,
    }:
    pkgs.writeShellApplication {
      name = "termfilechooser-yazi-wrapper";
      runtimeInputs = [
        fileManager
        terminal.package
        pkgs.bash
        pkgs.coreutils
      ];
      inheritPath = false;
      # `terminal.command` is escaped already, so a `$` in its quotes is literal.
      excludeShellChecks = [ "SC2016" ];
      text = ''
        # The daemon appends its own terminal argv after these six inputs. Replace
        # that tail with the selected provider's waiting command; setting TERMCMD
        # here would be too late for the daemon's expansion.
        exec ${package}/share/xdg-desktop-portal-termfilechooser/yazi-wrapper.sh \
          "$1" "$2" "$3" "$4" "$5" "$6" ${terminal.command}
      '';
    };
}
