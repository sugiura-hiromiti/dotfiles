# Tesseract, the engine of optical character recognition.
{
  layers.programs.tesseract.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      config = lib.mkIf config.dotfiles.programs.tesseract.active {
        home.packages = [ pkgs.tesseract ];
      };
    };
}
