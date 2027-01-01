{ lib, ... }:
{
  inputMethods = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    default = [ ];
    description = ''
      Fcitx5 の既定の group で、keyboard の後に並べる input method。
      先頭が既定になり、1 つもなければ keyboard が既定になる。ほかより
      前に置くには、`lib.mkBefore` で足す。
    '';
  };
}
