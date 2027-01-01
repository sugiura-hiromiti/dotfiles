{ lib, ... }:
{
  person = {
    name = lib.mkOption {
      type = lib.types.str;
      description = "commit に残す、本人の名前。";
    };
    email = lib.mkOption {
      type = lib.types.str;
      description = "commit に残す、本人の mail address。";
    };
  };
}
