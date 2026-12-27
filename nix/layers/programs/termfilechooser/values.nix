# xdg-desktop-portal-termfilechooser が、file を選ばせるために動かす command。
# 構成の package から作る。portal の Yazi の wrapper を、terminal の中で
# 動かす。`tests/wrapper.nix` は、これを偽の terminal と Yazi で動かす。
#
# - `package`：Yazi の wrapper を持つ、xdg-desktop-portal-termfilechooser。
# - `fileManager`：`bin/yazi` を持つ package。
# - `terminal`：terminal の `package` と、shell 用に escape した `command`。
#   `command` は、後ろに足された argv を実行し、それが終わると終了する。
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
      # `terminal.command` は escape 済みなので、その引用符の中の `$` は、
      # 文字のまま。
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
