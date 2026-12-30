# Darwin には、起動する desktop entry がない。
{
  layers.programs.terminal-exec.interface = {
    gui = true;
    platforms = [ "linux" ];
  };
}
