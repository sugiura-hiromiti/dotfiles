# ほかの単位から要求される単位（Feature か Program）の、`class` の構成での
# スイッチと要求。仕組みが、単位の directory の名前と `interface` から、
# 単位の entry（`dotfiles.<層>.<名前>`）に宣言する。だから、
# 単位のどの file も、自分の名前を値として書かない（`default.nix` の
# 4.1・4.2）。
#
# - `requests.<名前>`：単位が必要とする、同じ層と下の層の単位。
#   名前ごとに、理由を書く。単位は、要求をここに書く。同じ相手に書いた理由は、
#   merge される。
# - `requestedBy`：この単位を必要とするものと、その理由。効いている単位の
#   要求を、仕組みが、その単位の名前で書く。これがあると、
#   単位は既定で有効になる。
# - `enable`：選択。Host が書く。書かなければ、要求されている間だけ true。
# - `active`：読み取り専用。`enable` と同じ値で、GUI の session が要る単位
#   （`interface.gui`）は、それがなければ false。単位の module が entry の外に
#   書くものは、true の間だけ効く。条件は、仕組みが掛ける
#   （`configuration.nix`）。だから、Host が GUI の単位を選んでも、
#   text console の構成には、その単位のものが何も生成されない。
#
# 要求は、層を書かずに単位を名指す。だから、Feature と Program は、
# 同じ名前を持てない。Feature は目的で、Program は app で名付ける（3）。
#
# 次の 4 つは矛盾で、assertion が失敗する。
#
# - 要求されている単位を、Host が `false` にする。
# - Home の構成で、`interface.platforms` にない platform なのに、
#   単位を有効にする（NixOS と nix-darwin の構成の platform は、
#   class で決まる）。
# - この構成の、同じ層と下の層のどの単位にもない名前を要求する。
#   その単位がないか、上の層にある。
# - Program が、Feature と同じ名前を持つ。要求が、両方に届いてしまう。
#
# 単位を要求するものを見つけるために、仕組みは、それを要求できるすべての
# 単位の、要求の条件を評価する。Feature や Program のスイッチを読む条件は、
# 自分が決めるものを読むことがある。そのときは、要求が循環したときと
# 同じように、評価が止まる（4.5）。だから、要求は、`active` の条件の下にも
# 書かない。書かなくても、仕組みは、効いている単位の要求だけを数える。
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
  # ほかの単位から要求される単位の層。上から下の順（3）。単位が要求するのは、
  # 同じ層と下の層の単位。単位を要求するのは、同じ層と上の層の単位（4.2）。
  requested = [
    "features"
    "programs"
  ];
  position = lib.lists.findFirstIndex (other: other == layer) null requested;
  below = lib.drop position requested;
  above = lib.take (position + 1) requested;
  # 単位が要求できるもの。"Features and Programs" か "Programs"。
  targets = lib.concatMapStringsSep " and " (other: "${kinds.${other}}s") below;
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
      "but that is a Feature, and a unit requests only its own layer and the layers below. What a layer above decides, it writes in an option of `${path}`"
    else if classes == [ ] then
      "but no Feature has that name, and no Program with a module"
    else
      "but the Program has modules only of ${quote classes}, and `common` reaches every class. Write the request in a file of a class that the Program has";
  # `platforms`（nixpkgs の kernel の名前）を、メッセージに出すときの名前。
  platformLabels = {
    linux = "Linux";
    darwin = "Darwin";
  };
in
{
  _file = "the switches of `${path}`, which the mechanism declares (nix/loader/interface.nix)";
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
          enable = lib.mkEnableOption "the ${kind} ${name}" // {
            default = cfg.requestedBy != { };
            defaultText = lib.literalExpression "config.${path}.requestedBy != { }";
          };
          requestedBy = lib.mkOption {
            type = lib.types.attrsOf lib.types.str;
            default = { };
            example.media = "plays video files";
            description = "What needs the ${kind}, by name, each with the reason: the units that request it while they are active. It enables the ${kind} by default.";
          };
          active = lib.mkOption {
            type = lib.types.bool;
            readOnly = true;
            description =
              "Whether the modules of the ${kind} take effect. The mechanism sets it to `enable`"
              + lib.optionalString interface.gui ", and to false without a graphical session (`dotfiles.base.identity.runtime.session`)"
              + ".";
          };
          requests = lib.mkOption {
            type = lib.types.attrsOf (lib.types.separatedString "; ");
            default = { };
            example.mpv = "plays video files";
            description = "The ${targets} that the ${kind} needs, by name, each with the reason. While the ${kind} is active, the mechanism writes the reason in their `requestedBy`, under the name of the ${kind}.";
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
                      "while finding out whether `dotfiles.${other}.${requester}` requests `${name}`. If that goes in a circle, a request of it stands under a condition on a switch: write the request without the condition, because the mechanism counts only the requests of active units (nix/loader/interface.nix)"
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
              message = "${path}.enable is false, but requested by: ${
                lib.concatStringsSep ", " (
                  lib.mapAttrsToList (requester: reason: "${requester} (${reason})") cfg.requestedBy
                )
              }";
            }
            {
              assertion = shared == [ ];
              message = "${path} has the name of ${
                quote (map (other: "dotfiles.${other}.${name}") shared)
              }, but a request names a unit without its layer, and would reach both: a Feature is named for its purpose, and a Program for its app. Rename one (nix/loader/default.nix 3).";
            }
          ]
          ++ map (unit: {
            assertion = false;
            message = "${path} requests `${unit}`, ${absent unit} (nix/loader/default.nix 4.2).";
          }) unknown
          ++ lib.optional (class == "home" && interface.platforms != null) {
            assertion = !cfg.enable || lib.elem pkgs.stdenv.hostPlatform.parsed.kernel.name interface.platforms;
            message = "${path} is ${
              lib.concatMapStringsSep " and " (platform: platformLabels.${platform}) interface.platforms
            }-only, but it is enabled on ${pkgs.stdenv.hostPlatform.system}.";
          };
        };
      }
    )
  ];
}
