# exception（`default.nix` の 4.4）。規則ではないもの（一時的な措置、試み
# など）を、本体と分けて持つ。本体は、exception を読まない。
#
# 1 つの exception は、`nix/exception/<名前>/` という directory。
#
# - `exception.nix` は、`exception.<名前>` に、`reason`（理由）と `reviewBy`
#   （見直しの期限、YYYYMMDD）を書く。受け取るのは `lib`。
# - `layers/` の下の file は、`nix/` の下の同じ path の file と同じように、
#   単位の option を書く（`layers.nix`）。中身には、本体の規則が掛からない。
#
# `exception.nix` がないか、誤っているか、`reviewBy` を過ぎてから flake が
# 変わると、exception が書くものは、誤りと同じように、それを使う評価だけを
# 止める。変わった日は、`self.lastModifiedDate` の日。pure な評価には現在時刻が
# ないからで、flake の読み方で、ずれることがある。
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
  # flake が変わった日（YYYYMMDD）。
  today = builtins.substring 0 8 inputs.self.lastModifiedDate;

  # exception `name` の file `file` が option に渡す `value`。exception が
  # 止めるときは、エラー。関係のない機器で止まることもあるので、何が
  # 止まったかと、その理由と、次にすることを出す。
  guard =
    name: file: config: value:
    if !(lib.elem name entered) then
      throw "${file} は読まれない。`nix/exception/${name}` に、`reason` と `reviewBy` を書く `exception.nix` がない（nix/loader/default.nix 4.4）。"
    else
      let
        exception = config.exception.${name};
      in
      builtins.seq exception.reason (
        if today > exception.reviewBy then
          throw "${file} は読まれない。exception `nix/exception/${name}` は、見直しの期限（${exception.reviewBy}）を過ぎた（flake が変わった日は ${today}）。理由：${exception.reason}\n次にすること：利用者に報告する。exception を外すか、規則に移すか、`reviewBy` を延ばすかは、利用者が決める。自分の判断で延ばしたり、作り直したりしない（nix/loader/default.nix 4.4）。"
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
                  throw "`nix/exception/${name}/exception.nix` に `${option}`（${what}）がない。利用者は、それを見て、exception を残すかどうかを決める（nix/loader/default.nix 4.4）。";
              in
              {
                options = {
                  reason = lib.mkOption {
                    type = lib.types.nonEmptyStr;
                    default = missing "reason" "exception がある理由";
                    description = "exception がある理由。";
                  };
                  reviewBy = lib.mkOption {
                    type = lib.types.strMatching "[0-9]{8}" // {
                      description = "YYYYMMDD の日付";
                    };
                    default = missing "reviewBy" "見直しの期限、YYYYMMDD";
                    description = "見直しの期限（YYYYMMDD）。";
                  };
                };
              }
            )
          );
          default = { };
          description = "exception。名前で引く。本体は読まない（nix/loader/default.nix 4.4）。";
        };
      }
    ];
  };
}
