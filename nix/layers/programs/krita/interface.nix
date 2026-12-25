# Krita needs a graphical session. Its Home part takes it from nixpkgs, which
# builds it for Linux only; on Darwin, `darwin.nix` installs the Homebrew
# cask instead.
{
  layers.programs.krita.interface = {
    gui = true;
    platforms = [ "linux" ];
  };
}
