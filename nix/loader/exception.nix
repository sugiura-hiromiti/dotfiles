# exception（`default.nix` の 4.4）。規則ではないもの（一時的な措置、
# 試みなど）を、本体と分けて持つ。本体は、exception を読まない。
# `exception/` の下の `.nix` の file の項目を、`load.nix` と同じ形で受け取り、
# flake の input も受け取る。
#
# exception は、`exception/<名前>/` という directory。
# その `exception.nix` は、`exception.<名前>` に、`reason`（理由）と
# `reviewBy`（見直しの期限、YYYYMMDD）を書く。受け取るのは `lib`。
# exception のほかの `.nix` は、exception より下の path にある、
# 層の file として扱う（`layers.nix`）。`layers/` の下の file は、
# `nix/` の下の同じ path の file と同じように、単位の option を書く。
# 中身には、本体の規則が掛からない。
#
# exception が書くものは、誤りと同じように、それを使う評価だけを止める。
# 止まるのは、`exception.nix` がないとき、それが誤っているとき、`reviewBy` を
# 過ぎてから flake が変わったとき。変わった日は、`self.lastModifiedDate` の
# 日。pure な評価には現在時刻がないからで、flake の読み方で、
# 日がずれることがある。
#
# 届かない所。本体の module が、exception の宣言した option を、構成の中で
# 読んでも、止まらない。exception を外すと、評価が止まる。
{ lib }:
{ entries, inputs }:
let
  inherit (import ./file.nix { inherit lib; }) call returns;

  parts = lib.splitString "/";
  # `path` の file が、exception の entry かどうか。
  isEntry = path: lib.length (parts path) == 3 && lib.last (parts path) == "exception.nix";
  # entry のある exception。
  entered = map (path: lib.elemAt (parts path) 1) (lib.filter isEntry (lib.attrNames entries));
  # flake が変わった日（YYYYMMDD）。pure な評価には、現在時刻がない。
  today = builtins.substring 0 8 inputs.self.lastModifiedDate;

  # exception `name` の file `file` が option に渡す `value`。
  # exception が止めるときは、エラー。exception と関係のない機器で
  # 止まることもあるので、エラーには、何が止まったかと、その理由と、
  # 次にすることを出す。
  guard =
    name: file: config: value:
    if !(lib.elem name entered) then
      throw "${file} is not read: the exception `nix/exception/${name}` has no `exception.nix`, which writes `exception.${name}` with `reason` and `reviewBy` (nix/loader/default.nix 4.4)."
    else
      let
        exception = config.exception.${name};
      in
      builtins.seq exception.reason (
        if today > exception.reviewBy then
          throw "${file} is not read: the exception `nix/exception/${name}` was to be reviewed by ${exception.reviewBy}, and the flake changed on ${today}. Its reason: ${exception.reason}\nNext: report it to the user, who decides whether to remove the exception, to move what it does into the rules, or to extend its `reviewBy`. Do not extend it, or make it anew, on your own (nix/loader/default.nix 4.4)."
        else
          value
      );

  # `path` にある、exception の entry の module。
  entryModule =
    path: entry:
    let
      name = lib.elemAt (parts path) 1;
    in
    {
      _file = entry.file;
      exception.${name} = returns entry.file [ "exception" name ] (
        call entry.file { inherit lib; } entry.value
      );
    };
in
{
  # ほかの file の項目。`layers.nix` が受け取る形で、`path` は、exception より
  # 下の path。exception の `guard` を付ける。
  layers = lib.mapAttrsToList (
    path: entry:
    entry
    // {
      path = lib.concatStringsSep "/" (lib.drop 2 (parts path));
      guard = guard (lib.elemAt (parts path) 1) entry.file;
    }
  ) (lib.filterAttrs (path: _: !isEntry path) entries);

  module = {
    imports = lib.mapAttrsToList entryModule (lib.filterAttrs (path: _: isEntry path) entries) ++ [
      {
        _file = ./exception.nix;
        options.exception = lib.mkOption {
          type = lib.types.lazyAttrsOf (
            lib.types.submodule (
              { name, ... }:
              let
                # 書かれていない `option` の、エラー。
                missing =
                  option: what:
                  throw "`nix/exception/${name}/exception.nix` writes no `${option}`: ${what}. The user decides by it whether the exception stays (nix/loader/default.nix 4.4).";
              in
              {
                options = {
                  reason = lib.mkOption {
                    type = lib.types.nonEmptyStr;
                    default = missing "reason" "why the exception exists";
                    description = "Why the exception exists.";
                  };
                  reviewBy = lib.mkOption {
                    type = lib.types.strMatching "[0-9]{8}" // {
                      description = "date, as YYYYMMDD";
                    };
                    default = missing "reviewBy" "the date, YYYYMMDD, by which to review the exception";
                    description = "The date, YYYYMMDD, by which to review the exception.";
                  };
                };
              }
            )
          );
          default = { };
          description = "The exceptions, by name (nix/loader/default.nix 4.4). The body does not read them.";
        };
      }
    ];
  };
}
