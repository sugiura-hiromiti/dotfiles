{ lib, ... }:
{
  activateCommand = lib.mkOption {
    type = lib.types.str;
    description = "focus が当たったときに動かす command。";
  };
  deactivateCommand = lib.mkOption {
    type = lib.types.str;
    description = "focus が外れたときに動かす command。";
  };
}
