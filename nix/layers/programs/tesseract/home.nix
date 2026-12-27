# 光学文字認識（OCR）の engine の Tesseract。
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
