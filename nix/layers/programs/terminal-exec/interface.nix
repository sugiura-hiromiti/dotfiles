# xdg-terminal-exec needs a graphical session, and it starts the desktop
# entries of Linux, which Darwin does not have.
{
  layers.programs.terminal-exec.interface = {
    gui = true;
    platforms = [ "linux" ];
  };
}
