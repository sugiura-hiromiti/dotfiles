# Host `host` の、`class`（`home`・`nixos`・`darwin`）の構成の
# module（`default.nix` の 3・4.5）。単位が渡すものと、仕組みが entry に
# 宣言するスイッチ（`interface.nix`）。層は上から下へ、同じ層の単位は名前の順に
# 並べる。この順番が、`home.packages` のような list の順番を決める。
#
# 構成は、その class に module を渡すすべての単位の file を読み、どの単位が
# 効くかは、その後に決まる。だから、1 つの単位の構文エラーは、それを
# 使わない構成も止める。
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

  # `layer`（Host より下の層）の単位 `name` の module。Host は Feature を、その
  # 機器のすべての構成で選ぶので、Feature のスイッチは、その Feature の
  # module がない構成にも要る。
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

  # 入れ子の構成（上流の `specialisation`）の assertion を、外の構成の
  # assertion に並べる module。Home Manager はそれを調べないので、そこでの規則の
  # 違反（`configuration.nix`）が、黙って通ってしまう。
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
