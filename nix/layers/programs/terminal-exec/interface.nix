# xdg-terminal-exec には、GUI の session が要る。起動するのは Linux の
# desktop entry で、Darwin にはそれがない。
{
  layers.programs.terminal-exec.interface = {
    gui = true;
    platforms = [ "linux" ];
  };
}
