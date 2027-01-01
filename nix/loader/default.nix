# dotfiles の構造。目的と、そこから導いた役割と規則、それを守らせる仕組みが
# ある。構造で決められない判断の手順は、AGENTS.md に書く。
#
# ## 目的
#
# 1. 1 つの単位のコードが、target をまたいで 1 つの directory にまとまる。
# 2. どの `.nix` にも、path が指す option の中身だけを書く。この仕組みだけの
#    書き方はなく、上流（Home Manager・NixOS・nix-darwin・flake-parts）の知識
#    だけで読める。
# 3. 規則を、破っている自覚なしに書ける経路がない。間違いは、書く場所がない
#    ことで防ぎ、構造で防げないものは lint（`nix/tools/maintenance/lint/`）で
#    止める。
# 4. 一時的な措置と試みが、本体と分かれた 1 か所（exception）に集まり、
#    置き場所だけで「規則ではない」と分かる。
# 5. 文脈を知らない第三者が、path だけを手がかりに、何がどこにあるかを
#    読み取れる。
#
# ## 役割
#
# 何をどこに置くかは、役割で決める。単位は 1 つの directory で、次の 3 つの
# 層のどれかに入る。使うのは、同じ層か下の層の単位だけ。上から下へ並べてある。
#
# - Host（`layers/hosts/`）：何を使うかを選び、その機器に固有の事実を渡す。
#   deployment（同じ Host を動かす、実機や仮想機械の違い）も含む。
# - Feature（`layers/features/`）：目的のために、どの Program を使い、どう
#   組み合わせるかを決める。
# - Program（`layers/programs/`）：外から取り入れたもの 1 つ（app・service・
#   外部の module）を入れ、上流の option で設定する。名前も、それに合わせる。
#   どの Program のものでもない、自作の app と service も、1 つずつ Program に
#   する。
#
# 次のものは、単位ではない。
#
# - base（`layers/base/`）：どの構成にも入る、OS の設定の値。だれからも参照
#   されない。行き先の決まらないものを置く所ではない。「どの app にも属さない
#   土台」と決めていたときは、受け渡しの option も service も、ここに溜まった。
#   どの構成にも要る app と service は、Program にして、Feature `workstation`
#   が選ぶ。
# - library（`library/`）：どの単位の知識でもない、構成によって変わらない値と
#   関数。
# - exception（`exception/`）：規則として置くものではないもの。
# - 道具（`tools/`）：構成を材料に flake の出力を作る、flake-parts の module。
#
# ## 規則
#
# ### file に書くものは、path が決める
#
# 単位・base・library・exception の `.nix` は、すべて自動で読み込む。読み込み
# から外す印は作らない。道具と、そのテストだけは、`flake.nix` と、道具の
# `default.nix` が並べる。
#
# 単位と base の file は、同じ名前の directory の中の file に分けられる
# （`home.nix` なら `home/` の中）。class は、`home`・`nixos`・`darwin`。class
# で file を分けるのは、その行がどの評価に入るかを、読み解かずに済むように
# するため。
#
# - `programs/<名前>/<class>.nix`：上流の module（`imports` と設定）。
# - `programs/<名前>/options.nix`：ほかの単位が書く option と、ほかの単位に
#   見せる option。どの class でも、`dotfiles.programs.<名前>` に入る。option を
#   宣言できるのは、ここだけ。
# - `programs/<名前>/tests/`：その Program のテスト。Linux で動かす check
#   （`perSystem` の module）。道具のテストも、道具の `tests/` に置く。
# - `base/<class>/<option>.nix`・`hosts/<名前>/<class>/<option>.nix`：上流の
#   `<option>` の値。書けるのは、下の `os` に並べたものだけ。
# - `{features,hosts}/<名前>/settings.nix`：Program の option に書く値。class を
#   知らず、package も受け取らない。
# - `hosts/<名前>/interface.nix`：platform・network での名前・account・
#   deployment（`hosts.nix`）。NixOS の Host は、deployment ごとに、機器の報告
#   （`deployments/<deployment>/facter.json`）も持つ。installer が作る。
#   ない間は、その構成は flake の出力に入らない。
# - `<層>/<名前>/requires.nix`：その単位がないと働かない、ほかの単位の名前。
#   `values` を読むだけの単位は、挙げない。循環してもよい。どの class と
#   platform にも効くので、Linux と Mac の両方で選ばれる Program は、違いを
#   自分の中で見る。
# - `<層>/<名前>/values.nix`：構成によって変わらない値と関数。
#
# 引数は、名前を書いたものだけを受け取る。上流の module のもの、flake の input、
# `library`、`layers`（使ってよい層の `values`）、`identity`（どの Host・
# deployment・account・theme の構成か。`hosts.nix` の `declared`）がある。どの
# file が何を使うかが、引数で分かる。input のものは、overlay で `pkgs` に
# 混ぜずに、引数から使う。
#
# 名前は、directory にも option にも、コードの識別子と同じ綴りで書く。独自の
# 用語を増やさない。
#
# ### 値ごとに、持ち主は 1 つ
#
# - 値と関数は、何についての知識かで持ち主を決め、その単位に置く。ほかの単位と
#   共有しても、持ち主は変わらない。library に置くのは、どの単位の知識でもない
#   ものだけ。
# - 単位の間で渡すもの（起動する command・key・portal など）の option は、
#   受け取って使う Program が宣言する。書く側は、その Program を `requires` に
#   挙げる。自分の package や command を、ほかの単位に使わせる Program は、
#   `readOnly` の option で見せる。
# - 値の優先度を変えてよい（`mkDefault`・`mkForce` など）のは、Host だけ。
#   ほかの file の値を、黙って消してしまうから。`specialisation` の中は、元の
#   構成の値を替えるためのものなので、よい。Host に変えさせる既定値は、
#   Program の option に、`library.settings.defaults` で書く。
# - NixOS と nix-darwin の file から、Home の中身を書かない。Home からも、
#   それらの設定を読まない。NixOS に入る Home と、単独の Home を、同じものに
#   するため。
#
# ### 許したものだけを渡す
#
# - 禁じたものを外すのではなく、使ってよいものだけを、option と引数で渡す。
#   禁じたものの一覧には、漏れができる。
# - 単位の誤りで、`nix fmt` と `nix develop` を止めない（`flake.nix`）。直す
#   道具が使えなくなるから。構成は、止まってよい。
#
# ### 収まらないものは、すべて exception に置く
#
# - 1 つの exception は、`exception/<名前>/`。`exception.nix` に、`reason`
#   （理由）と `reviewBy`（見直しの期限。YYYYMMDD の数）を書く。`layers/` の
#   下の file は、`nix/layers/` の同じ path の file と同じように読まれるが、
#   lint は掛からない。
# - 規則を破らない一時的な措置も、本体に TODO のコメントで残さず、ここに置く。
# - 本体は、exception を外しても評価が通るようにする。
# - 追加と延命（期限の延長、作り直し）は、利用者が判断する。正当化のコストは
#   文章の長さではなく、偽りにくいもの（承認、上流のバグならそれを再現する
#   check）で払う。
#
# ### 規則からは決まらず、決めたこと
#
# - 単位を読む仕組みは、自作する。外の道具（den・denix・snowfall-lib・unify・
#   haumea）は、層の考えがないか、自作より大きいか、ほぼ止まっていた
#   （2027-01 に調べた）。
# - 単位の file を、flake-parts の module にはしない。path が指す option の
#   名前を、file の中にもう 1 度書くことになり、一致を確かめる検査が要る。
#   どの file からも構成の全体が見えて、層の向きも守れない。
# - Feature と、それが要求する Program は、同じ directory にまとめない。
#   複数の Feature が要求する Program（emacs・yazi・gh など）の置き場所が
#   なくなる。
# - `requires` は、class ごとに分けない。分けていたときは、片方の class でしか
#   選ばれず、どの構成でも使われない設定があった（816d43c7）。
# - どの Host も選んでいない Program（browser・terminal・greeter の、ほかの
#   候補）も、消さない。選ぶ単位が、名前を替えれば切り替えられるようにするため。
#   GUI の session の browser を選ぶのは、Host ではなく Feature `browser`。
#
# ## 構造でも lint でも止まらないもの
#
# 書くときとレビューで見る。
#
# - Program に、名前と関係のない設定を足すこと。取り入れたものでない名前
#   （`session` など）の Program を作ること。base の次に溜まり場になりやすい
#   のは、ここ。
# - base に、中身の自由な option（`home.file`・`home.sessionVariables`・
#   `system.activationScripts` など）で、app の設定を書くこと。
# - `requires` に挙げずに、ほかの Program の設定を書くこと。相手が構成に
#   入っていないときに止まるのは、その option を、相手が持ち込んでいる場合
#   だけ。上流にもとからある option（`programs.mcp` など）なら、黙って効かない。
# - library と `values.nix` に、持ち主の違う値を足すこと。`requires` に
#   挙げなくても読める。
# - 2 つの file が、同じ値を書くこと。module system が衝突と見なさない型
#   （`types.attrs` など）の option には、違う値を書いても、片方が黙って勝つ。
# - 選んだ Program に、その class の file がないこと。黙って、何も入らない。
# - だれも選ばない単位。評価されないので、壊れていても分からない。単位の
#   directory に入れ忘れた file（`features/foo.nix`）も、これになる。

# `nix/layers/` と `nix/exception/` の file を、path が指す option の中身として
# 読み、Host が選んだ単位から構成を作る、flake-parts の module。
{
  lib,
  config,
  inputs,
  ...
}:
let
  inherit (lib) mkOption types;
  hosts = import ./hosts.nix { inherit lib; };

  # 上から下の順。
  order = [
    "hosts"
    "features"
    "programs"
  ];
  # `layer` と、それより下の層。base は層ではないので、どの層も見えない。
  from =
    layer: lib.drop (lib.lists.findFirstIndex (other: other == layer) (lib.length order) order) order;

  # `layer` の file が、名前で受け取るもの。ほかの単位は、`values` だけが見える。
  arguments =
    layer:
    removeAttrs inputs [ "self" ]
    // {
      inherit (config) library;
      layers = lib.genAttrs (from layer) (
        other: lib.mapAttrs (_: unit: { inherit (unit) values; }) config.layers.${other}
      );
    }
    # NixOS の中の Home は、単独の Home と同じものにする。
    // lib.genAttrs [
      "osConfig"
      "nixosConfig"
      "darwinConfig"
    ] (name: throw "Home は、`${name}` を読まない。両方が要る値は、Program の `options.nix` で宣言する。");
  # file を、上流の module にする。`place` は、file に見せる引数と、中身を置く所を
  # 決める。`given` は、どの file にも渡す引数。
  module =
    given: place: file:
    let
      content = lib.toFunction (import file);
      wanted = lib.functionArgs content;
    in
    {
      _file = file;
      imports = [
        (lib.setFunctionArgs (place (args: content (builtins.intersectAttrs wanted (args // given)))) (
          removeAttrs wanted (lib.attrNames given)
        ))
      ];
    };
  # Program の file は、上流の module の短い書き方（`imports` と、設定）。
  program = module (arguments "programs") (
    content: args:
    let
      upstream = content args;
    in
    {
      imports = upstream.imports or [ ];
      config = removeAttrs upstream [ "imports" ];
    }
  );
  # Program の `options.nix` は、自分の名前の下に宣言する option。
  declaration =
    name:
    module (arguments "programs") (
      content: args: { options.dotfiles.programs.${name} = content args; }
    );
  # Host と Feature の `settings` は、Program の option に書く値。見えるのも、それだけ。
  settings =
    layer:
    module (arguments layer) (
      content: args: {
        config.dotfiles = content {
          inherit (args) lib identity;
          config = args.config.dotfiles;
        };
      }
    );
  # base と Host の file は、上流の option `name` の中身。見えるのも、それだけ。
  system =
    layer: name:
    module (arguments layer) (
      content: args: {
        config.${name} = content {
          inherit (args) lib pkgs identity;
          config.${name} = args.config.${name};
        };
      }
    );

  # `directory` の下の file を、`root` からの path が指す option に入れる。
  mount =
    guard: root: directory:
    map (
      file:
      let
        path = map (lib.removeSuffix ".nix") (
          lib.path.subpath.components (lib.path.removePrefix root file)
        );
        # Host の class の中だけは、上流の option の名前の分、1 つ深い。
        depth =
          if lib.elemAt path 1 == "hosts" && lib.length path > 4 && classes ? ${lib.elemAt path 3} then
            5
          else
            4;
        option = lib.take depth path;
      in
      lib.setAttrByPath option (
        guard (
          if
            lib.elem (lib.last option) [
              "interface"
              "requires"
              "values"
            ]
          then
            { imports = [ file ]; }
          else
            [ file ]
        )
      )
    ) (lib.fileset.toList (lib.fileset.fileFilter (file: file.hasExt "nix") directory));

  # file を import する option の型。`types.submodule` は使えない。attribute set の
  # `imports` を、option と見なす。
  imported =
    specialArgs: module:
    types.submoduleWith {
      inherit specialArgs;
      modules = [ module ];
    };
  # 構成によらない値と関数。
  values = specialArgs: imported specialArgs { freeformType = types.lazyAttrsOf types.raw; };
  # file を並べる option。読むときに `wrap` で包む。
  files =
    wrap:
    mkOption {
      type = types.listOf types.path;
      default = [ ];
      apply = map wrap;
    };
  # base と Host が直接書ける、上流の option の名前。OS そのものの設定に限る。
  # ここにない app と service（`programs`・`services` など）は、Program に置く。
  os = [
    "boot"
    "fileSystems"
    "fonts"
    "hardware"
    "home"
    "i18n"
    "networking"
    "nix"
    "nixpkgs"
    "powerManagement"
    "security"
    "system"
    "time"
    "users"
    "zramSwap"
  ];
  systems = layer: lib.mapAttrs (_: _: lib.genAttrs os (name: files (system layer name))) classes;
  unit = layer: own: {
    imports = [ own ];
    options = {
      # 使うほかの単位の名前。
      requires = mkOption {
        type = imported { } {
          options = lib.genAttrs (lib.remove "hosts" (from layer)) (
            layer:
            mkOption {
              type = types.listOf (types.enum (lib.attrNames config.layers.${layer}));
              default = [ ];
            }
          );
        };
        default = { };
      };
      values = mkOption {
        type = values (arguments layer);
        default = { };
      };
    };
  };
  units = {
    hosts =
      { name, ... }:
      {
        options = systems "hosts" // {
          settings = files (settings "hosts");
          interface = mkOption { type = imported { } (hosts.interface config.systems name); };
        };
      };
    features.options.settings = files (settings "features");
    programs =
      { name, ... }:
      {
        options = lib.mapAttrs (_: _: files program) classes // {
          options = files (declaration name);
          # `perSystem` の module。単位の module も受け取る。
          tests = files (module (arguments "programs" // { inherit (config) layers; }) lib.id);
        };
      };
  };

  modules =
    class: identity:
    let
      host = config.layers.hosts.${identity.host};
      required =
        unit:
        lib.concatLists (
          lib.mapAttrsToList (
            layer:
            map (name: {
              key = "${layer}/${name}";
              inherit (config.layers.${layer}.${name}) requires;
            })
          ) unit.requires
        );
      chosen = map (one: one.key) (
        builtins.genericClosure {
          startSet = required host;
          operator = required;
        }
      );
      of =
        layer:
        lib.attrValues (
          lib.filterAttrs (name: _: lib.elem "${layer}/${name}" chosen) config.layers.${layer}
        );
    in
    [ { _module.args = { inherit identity; }; } ]
    ++ lib.concatMap (unit: unit.settings) ([ host ] ++ of "features")
    ++ lib.concatMap (unit: unit.options ++ unit.${class}) (of "programs")
    ++ lib.concatMap (unit: lib.concatLists (lib.attrValues unit.${class})) [
      host
      config.layers.base
    ];

  # nixos-facter が作る、deployment の機器の報告。installer が、この path に書く。
  report =
    { host, deployment, ... }: "nix/layers/hosts/${host}/deployments/${deployment}/facter.json";

  # 構成の class。構成を作る関数（`make`）と、構成が入る flake の出力（`output`）と、
  # build する derivation が構成のどこにあるか（`derivation`）。
  classes = {
    home = {
      output = "homeConfigurations";
      derivation = [ "activationPackage" ];
      make =
        system:
        { identity, ... }:
        inputs.home-manager.lib.homeManagerConfiguration {
          pkgs = import inputs.nixpkgs { inherit system; };
          modules = modules "home" identity;
        };
    };
    nixos = {
      output = "nixosConfigurations";
      derivation = [
        "config"
        "system"
        "build"
        "toplevel"
      ];
      make =
        system:
        { identity, homes, ... }:
        inputs.nixpkgs.lib.nixosSystem {
          inherit system;
          modules = [
            inputs.home-manager.nixosModules.home-manager
            {
              hardware.facter.reportPath = ../.. + "/${report identity}";
              home-manager.users = lib.mapAttrs (_: home: { imports = modules "home" home; }) homes;
            }
          ]
          ++ modules "nixos" identity;
        };
    };
    darwin = {
      output = "darwinConfigurations";
      derivation = [ "system" ];
      make =
        system:
        { identity, ... }:
        inputs.nix-darwin.lib.darwinSystem {
          inherit system;
          modules = modules "darwin" identity;
        };
    };
  };
  # Host が宣言する構成 1 つ。道具は、この形で読む。
  configuration =
    class: system: one:
    let
      inherit (one) identity;
      inherit (classes.${class}) output derivation make;
    in
    lib.nameValuePair identity.name (
      {
        inherit identity system;
        inherit (one) default;
        # 評価できるかどうか。できるものだけを、flake の出力に入れる。
        ready = true;
        configuration = make system one;
        attrPath = [
          output
          identity.name
        ]
        ++ derivation;
        check = "build-${class}-${identity.name}";
      }
      // lib.optionalAttrs (class == "nixos") {
        report = report identity;
        ready = builtins.pathExists (../.. + "/${report identity}");
      }
    );

  # flake の出力に入れる構成。class と名前で引く。
  ready = lib.mapAttrs (_: lib.filterAttrs (_: one: one.ready)) config.configurations;

  # flake が変わった日（YYYYMMDD の数）。pure な評価には、現在時刻がない。
  today = lib.toInt (builtins.substring 0 8 inputs.self.lastModifiedDate);
  exceptions = lib.mapAttrsToList (
    name: _:
    let
      root = ../exception + "/${name}";
      inherit (import (root + "/exception.nix")) reason reviewBy;
      # どちらの欄も、必ず書く。期限を過ぎたら、それを読む評価だけが止まる。
      guard = builtins.seq reason (
        lib.throwIf (
          today > reviewBy
        ) "exception `${name}` は、見直しの期限（${toString reviewBy}）を過ぎた。自分の判断で延ばさず、利用者に報告する。理由：${reason}"
      );
    in
    mount guard root (root + "/layers")
  ) (lib.optionalAttrs (builtins.pathExists ../exception) (builtins.readDir ../exception));
in
{
  imports = mount lib.id ../. ../layers ++ lib.concatLists exceptions;
  options = {
    configurations = mkOption {
      type = types.lazyAttrsOf (types.lazyAttrsOf types.raw);
      readOnly = true;
      description = "Host が宣言する構成。class と名前で引く。";
    };
    library = mkOption { type = types.lazyAttrsOf (values { }); };
    layers =
      lib.genAttrs order (
        layer:
        mkOption {
          type = types.lazyAttrsOf (types.submodule (unit layer units.${layer}));
        }
      )
      // {
        # どの構成にも入る、OS の設定。単位ではなく、だれからも参照されない。
        base = systems "base";
      };
  };
  config = {
    library = lib.mapAttrs' (
      file: _:
      lib.nameValuePair (lib.removeSuffix ".nix" file) { imports = [ (../library + "/${file}") ]; }
    ) (builtins.readDir ../library);
    configurations = lib.mapAttrs (
      class: _:
      lib.listToAttrs (
        lib.concatLists (
          lib.mapAttrsToList (
            host:
            { interface, ... }:
            map (configuration class interface.system) ((hosts.declared host interface).${class} or [ ])
          ) config.layers.hosts
        )
      )
    ) classes;
    flake = lib.mapAttrs' (
      class: ones:
      lib.nameValuePair classes.${class}.output (lib.mapAttrs (_: one: one.configuration) ones)
    ) ready;
    perSystem =
      { system, ... }:
      {
        # どの構成も、check が build する。
        checks = lib.concatMapAttrs (
          _: ones:
          lib.mapAttrs' (
            _: one: lib.nameValuePair one.check (lib.getAttrFromPath one.attrPath config.flake)
          ) (lib.filterAttrs (_: one: one.system == system) ones)
        ) ready;
        # 単位のテストは、Linux の program と VM を動かす。
        imports = lib.optionals (lib.hasSuffix "-linux" system) (
          lib.concatMap (unit: unit.tests) (lib.attrValues config.layers.programs)
        );
      };
  };
}
