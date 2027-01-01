{ config, lib, ... }:
{
  package = lib.mkOption {
    type = lib.types.package;
    default = config.programs.glide-browser.finalPackage;
    readOnly = true;
    description = "入れた Glide の package。";
  };
}
