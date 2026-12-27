# 単位が、Host `host` の、`class`（`home`・`nixos`・`darwin`）の構成に渡す
# module（`default.nix` の 3・4.5）。flake 側の単位（`layers`）から集める。
# Host と、Feature・Program・base の各単位の、`common` と `class` の
# module と、仕組みが entry に宣言するスイッチ（`interface.nix`）。
# スイッチは、すべての Feature と、この構成に module を渡す Program の分。
# Host は、機器で使う Feature を、その機器のすべての構成で選ぶ。
# Feature は、そのうちのどれで効くかを告げない。だから、どの Feature の
# スイッチも、すべての構成にある。
#
# module の順番は、層は上から下へ、同じ層の単位は名前の順。
# この順番が、`home.packages` のような list の順番を決める。
#
# Home には、入れ子の構成（上流の `specialisation`）の assertion を、
# 外の構成の assertion に並べる module も渡す。Home Manager は、入れ子の
# 構成の assertion を調べないので、これがないと、そこでの規則の違反
# （`configuration.nix`）が、黙って通る。
#
# Host の class の file のうち、`targets` のどれも読まないものがあると、
# その Host の構成が止まる。黙って捨てられる file を作らないため（4.1）。
#
# 届かない所。構成は、その class に module を渡すすべての単位の file を読む。
# どの単位が効くかは、読んだ後に決まる。だから、1 つの単位の構文エラーは、
# それを使わない構成も止める。Linux 専用の Program の誤りで、Darwin の Home も
# 止まる。devShell と formatter は、止まらない（4.3）。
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
      "The Host `${host}` has modules of ${quote unread}, but its `interface` names no such target, so no configuration reads them (nix/loader/default.nix 4.1)."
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
      _file = "the assertions of the nested configurations (nix/loader/modules.nix)";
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
