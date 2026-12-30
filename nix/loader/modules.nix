# 単位が、Host `host` の、`class`（`home`・`nixos`・`darwin`）の構成に渡す
# module（`default.nix` の 3・4.5）。Host・Feature・Program・base の単位の、
# `common` と `class` の module と、仕組みが entry に宣言するスイッチ
# （`interface.nix`）。
#
# スイッチがあるのは、すべての Feature と、この構成に module を渡す Program。
# Host は Feature を、その機器のすべての構成で選ぶので、Feature のスイッチは、
# その Feature の module がない構成にも要る。
#
# 層は上から下へ、同じ層の単位は名前の順に並べる。この順番が、
# `home.packages` のような list の順番を決める。
#
# Home には、入れ子の構成（上流の `specialisation`）の assertion を、外の構成の
# assertion に並べる module も渡す。Home Manager は、それを調べないので、
# そこでの規則の違反（`configuration.nix`）が、黙って通ってしまう。
#
# `targets` のどれも読まない class の file が Host にあると、その Host の構成が
# 止まる。黙って捨てられる file を作らないため（4.1）。
#
# 届かない所。構成は、その class に module を渡すすべての単位の file を読み、
# どの単位が効くかは、その後に決まる。だから、1 つの単位の構文エラーは、
# それを使わない構成も止める（Linux 専用の Program の誤りで、Darwin の Home も
# 止まる）。devShell と formatter は、止まらない（4.3）。
{ lib }:
layers:
{ class, host }:
let
  inherit (import ./file.nix { inherit lib; }) quote;
  switches = import ./interface.nix { inherit lib; };

  ofHost =
    let
      unit = layers.hosts.${host};
      unread = lib.filter (other: unit.${other} != [ ]) (
        lib.subtractLists unit.interface.targets [
          "home"
          "nixos"
          "darwin"
        ]
      );
    in
    lib.throwIf (unread != [ ])
      "Host `${host}` に ${quote unread} の module があるが、`interface` の `targets` にないので、どの構成も読まない（nix/loader/default.nix 4.1）。"
      (unit.common ++ unit.${class});

  # `layer`（Host より下の層）の単位 `name` の module。
  ofUnit =
    layer: name: unit:
    let
      modules = unit.common ++ unit.${class};
    in
    lib.optional (unit ? interface && (layer == "features" || modules != [ ])) (switches {
      inherit layer name class;
      inherit (unit) interface;
      units = layers;
    })
    ++ modules;

  nestedAssertions =
    { config, ... }:
    {
      _file = "入れ子の構成の assertion（nix/loader/modules.nix）";
      assertions = lib.concatLists (
        lib.mapAttrsToList (
          name:
          { configuration, ... }:
          map (
            assertion: assertion // { message = "specialisation.${name}: ${assertion.message}"; }
          ) configuration.assertions
        ) config.specialisation
      );
    };
in
lib.optional (class == "home") nestedAssertions
++ ofHost
++ lib.concatMap (layer: lib.concatLists (lib.mapAttrsToList (ofUnit layer) layers.${layer})) [
  "features"
  "programs"
  "base"
]
