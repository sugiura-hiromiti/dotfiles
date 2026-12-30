# Feature と Program の、`class` の構成でのスイッチと要求。仕組みが、単位の
# directory の名前と `interface` から、単位の entry（`dotfiles.<層>.<名前>`）に
# 宣言する（`default.nix` の 4.1・4.2）。
#
# - `requests.<名前>`：単位が必要とする、同じ層と下の層の単位。単位が、理由を
#   書く。
# - `requestedBy`：この単位を必要とするものと、その理由。仕組みが、効いている
#   単位の `requests` から写す。
# - `enable`：選択。Host が書く。書かなければ、要求されている間だけ true。
# - `active`：読み取り専用。`enable` と同じ値で、GUI の session が要る単位
#   （`interface.gui`）は、それがなければ false。単位の module が entry の外に
#   書くものは、true の間だけ効く（`configuration.nix`）。だから、Host が GUI の
#   単位を選んでも、text console の構成には、その単位のものが生成されない。
#
# 次の 4 つは矛盾で、assertion が失敗する。
#
# - 要求されている単位を、Host が `false` にする。
# - Home の構成で、`interface.platforms` にない platform なのに、単位を有効に
#   する（NixOS と nix-darwin の構成の platform は、class で決まる）。
# - この構成の、同じ層と下の層のどの単位にもない名前を要求する。
# - Program が、Feature と同じ名前を持つ。要求は、層を書かずに単位を名指すので、
#   両方に届いてしまう。Feature は目的で、Program は app で名付ける（3）。
#
# 要求は、Feature や Program のスイッチを読む条件の下に書かない（`active` も
# 同じ）。仕組みは、単位を要求するものを見つけるために、要求の条件を評価する。
# だから、要求が循環したときと同じように、評価が止まることがある（4.5）。
# 条件を付けなくても、仕組みは、効いている単位の要求だけを数える。
#
# `units` は、すべての単位（flake 側の `layers`）。この構成にない単位を
# 要求したときに、どこで要求するかを言うのに使う。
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
