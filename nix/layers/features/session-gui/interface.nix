# この session は Linux で動き、構成の session が GUI のときにだけ効く。
{
  layers.features.session-gui.interface = {
    gui = true;
    platforms = [ "linux" ];
  };
}
