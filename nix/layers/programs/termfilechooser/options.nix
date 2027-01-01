{ lib, ... }:
{
  fileManager.package = lib.mkOption {
    type = lib.types.package;
    description = "`bin/yazi` を持つ package。`--chooser-file` と `--cwd-file` を受け付けるもの。";
  };
  terminal = {
    package = lib.mkOption {
      type = lib.types.package;
      description = "terminal の package。wrapper の `PATH` に入る。";
    };
    command = lib.mkOption {
      type = lib.types.str;
      description = "後ろに足された argv を terminal の中で実行し、それが終わると終わる command。shell 用に escape したもの。";
    };
  };
}
