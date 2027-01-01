{ config, lib, ... }:
{
  package = lib.mkOption {
    type = lib.types.package;
    default = config.programs.yazi.package;
    defaultText = lib.literalExpression "config.programs.yazi.package";
    readOnly = true;
    description = "入れた Yazi の package。";
  };
}
