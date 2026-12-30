# xdg-desktop-portal-termfilechooser が、file を選ばせるために動かす command。
# 上流の Yazi の wrapper を、terminal の中で動かす。引数は、`home.nix` の
# 同じ名前の option の値。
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
        # daemon が 6 つの引数の後ろに足す、自分の terminal の argv を、選んだ
        # terminal の command に替える。TERMCMD をここで書いても、daemon が
        # 展開した後なので間に合わない。
        exec ${package}/share/xdg-desktop-portal-termfilechooser/yazi-wrapper.sh \
          "$1" "$2" "$3" "$4" "$5" "$6" ${terminal.command}
      '';
    };
}
