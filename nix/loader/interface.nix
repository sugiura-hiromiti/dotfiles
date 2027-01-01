# Feature と Program の、`class` の構成でのスイッチと要求。仕組みが、単位の
# entry（`dotfiles.<層>.<名前>`）に宣言する（`default.nix` の 4.1・4.2）。
#
# 要求は、Feature や Program のスイッチを読む条件の下に書かない（`active` も
# 同じ）。仕組みは、単位を要求するものを見つけるために、要求の条件を評価する。
# だから、要求が循環したときと同じように、評価が止まることがある（4.5）。条件を
# 付けなくても、仕組みは、効いている単位の要求だけを数える。
#
# NixOS の system は、Home を埋め込む（`assembly.nix`）。両方に module を持つ
# 単位は、両方で効くか、どちらでも効かない。要求か `enable` を片方の class の
# file にだけ書くと、もう片方の module が黙って抜けるので、止める。Darwin の
# system は Home を埋め込まないので、そこでは調べられない。
#
# `units` は、すべての単位（flake 側の `layers`）。この構成にない単位を
# 要求したときに、どこで要求するかを言うのと、単位がどの class に module を
# 持つかを調べるのに使う。
{ lib }:
{
  layer,
  name,
  interface,
  class,
  units,
}:
let
  inherit (import ./file.nix { inherit lib; }) quote;
  path = "dotfiles.${layer}.${name}";
  kinds = {
    features = "Feature";
    programs = "Program";
  };
  kind = kinds.${layer};
  # ほかの単位から要求される単位の層。上から下の順（3）。単位が要求するのは
  # `below` の単位、単位を要求するのは `above` の単位。どちらも、同じ層を含む
  # （4.2）。
  requested = [
    "features"
    "programs"
  ];
  position = lib.lists.findFirstIndex (other: other == layer) null requested;
  below = lib.drop position requested;
  above = lib.take (position + 1) requested;
  # 単位が、NixOS の system と、その中の Home の、両方に module を渡すか。
  paired =
    let
      unit = units.${layer}.${name};
    in
    class == "nixos" && (unit.common != [ ] || (unit.home != [ ] && unit.nixos != [ ]));
  # 単位が要求できるもの。"Feature・Program" か "Program"。
  targets = lib.concatMapStringsSep "・" (other: kinds.${other}) below;
  # この構成のどの単位も受けない要求 `unit` の、受けない理由。
  absent =
    unit:
    let
      # 相手が module を持つ class。Feature のスイッチは、どの構成にもある
      # （`modules.nix`）ので、相手は Program。
      classes = lib.filter (other: units.programs.${unit}.${other} or [ ] != [ ]) [
        "home"
        "nixos"
        "darwin"
      ];
    in
    if units.features ? ${unit} then
      "それは Feature で、要求できるのは、同じ層と下の層の単位だけ。上の層が決めることは、上の層が `${path}` の option に書く"
    else if classes == [ ] then
      "その名前の Feature も、module を持つ Program もない"
    else
      "その Program が module を持つのは ${quote classes} だけで、`common` に書いた要求は、どの class にも届く。Program が module を持つ class の file に書く";
  # `platforms`（nixpkgs の kernel の名前）を、メッセージに出すときの名前。
  platformLabels = {
    linux = "Linux";
    darwin = "Darwin";
  };
in
{
  _file = "仕組みが宣言する、`${path}` のスイッチ（nix/loader/interface.nix）";
  imports = [
    (
      { config, pkgs, ... }:
      let
        cfg = config.dotfiles.${layer}.${name};
        # `layers` の単位のうち、この構成で要求を受けるもの。
        # 仕組みがスイッチを宣言した単位。
        takers =
          layers:
          lib.concatMap (
            other:
            lib.attrNames (lib.filterAttrs (_: entry: entry ? requests) (config.dotfiles.${other} or { }))
          ) layers;
        # 同じ層と下の層（`below`）の、どの単位も受けない名前への要求。
        unknown = lib.subtractLists (takers below) (lib.attrNames cfg.requests);
        # この単位と同じ名前の単位がある、上の層。
        shared = lib.filter (other: lib.elem name (takers [ other ])) (lib.remove layer above);
      in
      {
        options.dotfiles.${layer}.${name} = {
          enable = lib.mkOption {
            type = lib.types.bool;
            default = cfg.requestedBy != { };
            defaultText = lib.literalExpression "config.${path}.requestedBy != { }";
            description = "${kind} の ${name} を使うかどうか。";
          };
          requestedBy = lib.mkOption {
            type = lib.types.attrsOf lib.types.str;
            default = { };
            example.media = "動画の file を再生する";
            description = "この ${kind} を要求している、効いている単位と、その理由。1 つでもあれば、既定で有効になる。";
          };
          active = lib.mkOption {
            type = lib.types.bool;
            readOnly = true;
            description =
              "${kind} の module が効くかどうか。仕組みが `enable` と同じ値にする。"
              + lib.optionalString interface.gui "GUI の session（`dotfiles.base.identity.runtime.session`）でなければ、false にする。";
          };
          requests = lib.mkOption {
            type = lib.types.attrsOf (lib.types.separatedString "; ");
            default = { };
            example.mpv = "動画の file を再生する";
            description = "この ${kind} が必要とする ${targets} と、その理由。効いている間、仕組みが、相手の `requestedBy` に写す。";
          };
        };

        config = {
          dotfiles.${layer}.${name} = {
            active = cfg.enable && (!interface.gui || config.dotfiles.base.identity.runtime.session == "gui");
            # 同じ層と上の層の単位の要求。構成に、その層がないこともある。
            requestedBy = lib.mkMerge (
              map (
                other:
                lib.concatMapAttrs (
                  requester: entry:
                  lib.optionalAttrs
                    (builtins.addErrorContext
                      "`dotfiles.${other}.${requester}` が `${name}` を要求するかどうかを調べている。循環するなら、要求が、スイッチを読む条件の下にある。仕組みは、効いている単位の要求だけを数えるので、条件を付けずに書く（nix/loader/interface.nix）"
                      ((entry.requests or { }) ? ${name} && entry.active)
                    )
                    {
                      ${requester} = entry.requests.${name};
                    }
                ) (config.dotfiles.${other} or { })
              ) above
            );
          };

          assertions = [
            {
              assertion = cfg.enable || cfg.requestedBy == { };
              message = "${path}.enable は false だが、次のものが要求している：${
                lib.concatStringsSep "、" (
                  lib.mapAttrsToList (requester: reason: "${requester}（${reason}）") cfg.requestedBy
                )
              }";
            }
            {
              assertion = shared == [ ];
              message = "${path} と ${
                quote (map (other: "dotfiles.${other}.${name}") shared)
              } が同じ名前を持つ。要求は、層を書かずに単位を名指すので、両方に届いてしまう。Feature は目的で、Program は app で名付ける。どちらかの名前を変える（nix/loader/default.nix 3）。";
            }
          ]
          ++ map (unit: {
            assertion = false;
            message = "${path} が `${unit}` を要求している。${absent unit}（nix/loader/default.nix 4.2）。";
          }) unknown
          ++ lib.optional paired (
            let
              homes = config.home-manager.users;
              # 単位が効いている Home。
              using = lib.attrNames (lib.filterAttrs (_: home: home.dotfiles.${layer}.${name}.active) homes);
            in
            {
              # Home のない Host では、system だけで効く。
              assertion = homes == { } || cfg.active == (using != [ ]);
              message = "${path} は、system と、その中の Home の、片方でしか効いていない（${
                if cfg.active then "system" else "Home の ${lib.concatStringsSep "・" using}"
              } だけ）。片方の class の file にだけ書いた要求か `enable` を、両方に届く `common.nix` に移す（nix/loader/interface.nix）。";
            }
          )
          ++ lib.optional (class == "home" && interface.platforms != null) {
            assertion = !cfg.enable || lib.elem pkgs.stdenv.hostPlatform.parsed.kernel.name interface.platforms;
            message = "${path} は ${
              lib.concatMapStringsSep "・" (platform: platformLabels.${platform}) interface.platforms
            } 専用だが、${pkgs.stdenv.hostPlatform.system} で有効になっている。";
          };
        };
      }
    )
  ];
}
