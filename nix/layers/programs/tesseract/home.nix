# 光学文字認識（OCR）の engine の Tesseract。
{
  layers.programs.tesseract.home =
    {
      pkgs,
      ...
    }:
    {
      home.packages = [ pkgs.tesseract ];
    };
}
