# 仕組みが Host から作る構成（`nix/loader/assembly.nix`）を、
# 偽の file で試す。構成の名前と、構成を見分ける値と、それぞれの構成が受け取る
# module と、構成を入れる flake の出力と、Host の誤りが止めるもの
# （`nix/loader/default.nix` の 3・4.3）。通れば、`true` を返す。
#
# `default.nix` と同じく、`kept` は、規則を守る偽の file。規則を破る例は、
# どれも、file を置き換えるか加える。
{
  lib,
  load,
  entriesOf,
  expect,
  evaluates,
  nesting,
}:
let
  # どの構成も宣言するもの。
  declarations = {
    imports = [ nesting ];
    options.assertions = lib.mkOption { type = lib.types.listOf lib.types.raw; };
  };
  # input が構成の module から作るものの、偽物。どの関数が、
  # どの platform のために、module を受け取ったかを残す。
  evaluate =
    made: modules:
    (lib.evalModules { modules = [ declarations ] ++ modules; }).config // { inherit made; };
  inputs = {
    nixpkgs = {
      # Home の package は、platform の名前にする。
      outPath = builtins.toFile "nixpkgs.nix" "{ system }: system";
      lib.nixosSystem = { system, modules }: evaluate "NixOS on ${system}" modules;
    };
    home-manager = {
      lib.homeManagerConfiguration = { pkgs, modules }: evaluate "a Home on ${pkgs}" modules;
      nixosModules.home-manager.options.home-manager.users = lib.mkOption {
        type = lib.types.attrsOf (lib.types.submoduleWith { modules = [ declarations ]; });
      };
    };
    nix-darwin.lib.darwinSystem = { system, modules }: evaluate "nix-darwin on ${system}" modules;
  };

  # `files` の flake 側。platform は 2 つで、報告があるのは、
  # `linux` の deployment `ready` だけ。
  flake =
    files:
    (lib.evalModules {
      modules = [
        (load {
          inherit inputs;
          entries = entriesOf files;
          reports = [ "nix/layers/hosts/linux/deployments/ready/facter.json" ];
        })
        {
          options.systems = lib.mkOption { type = lib.types.listOf lib.types.str; };
          config.systems = [
            "aarch64-darwin"
            "x86_64-linux"
          ];
        }
      ];
    }).config;

  # Host か base の単位の module。構成がこの module を持つことを、
  # base の単位 `b` の entry に書く。
  says = place: { dotfiles.base.b.seen = [ place ]; };

  kept = {
    "library/shared.nix" = {
      library.shared.value = "library";
    };
    "layers/base/identity/values.nix" = {
      layers.base.identity.values.runtime = {
        defaults = {
          theme = "light";
          session = "gui";
        };
        themes = [
          "dark"
          "light"
        ];
        sessions = [
          "gui"
          "tty"
        ];
      };
    };
    "layers/base/identity/common.nix" = {
      layers.base.identity.common.options.dotfiles.base.identity = lib.mkOption {
        type = lib.types.raw;
      };
    };
    "layers/base/b/common.nix" = {
      layers.base.b.common = {
        options.dotfiles.base.b.seen = lib.mkOption { type = lib.types.listOf lib.types.str; };
        config = says "base common";
      };
    };
    "layers/base/b/nixos.nix" = {
      layers.base.b.nixos = says "base nixos";
    };
    # account と deployment が 2 つずつあり、theme と session は既定に任せる
    # Host。
    "layers/hosts/linux/interface.nix" = {
      layers.hosts.linux.interface = {
        system = "x86_64-linux";
        targets = [
          "home"
          "nixos"
        ];
        accounts = [
          "a"
          "b"
        ];
        primaryAccount = "b";
        deployments = [
          "pending"
          "ready"
        ];
      };
    };
    "layers/hosts/linux/common.nix" = {
      layers.hosts.linux.common = says "linux common";
    };
    "layers/hosts/linux/home.nix" = {
      layers.hosts.linux.home = says "linux home";
    };
    "layers/hosts/linux/nixos.nix" = {
      layers.hosts.linux.nixos = says "linux nixos";
    };
    # account と deployment が 1 つずつで、theme と session が 2 つずつある
    # Host。
    "layers/hosts/mac/interface.nix" = {
      layers.hosts.mac.interface = {
        system = "aarch64-darwin";
        targets = [
          "darwin"
          "home"
        ];
        accounts = [ "a" ];
        deployments = [ "native" ];
        runtime = {
          themes = [
            "dark"
            "light"
          ];
          sessions = [
            "gui"
            "tty"
          ];
        };
      };
    };
    "layers/hosts/mac/darwin.nix" = {
      layers.hosts.mac.darwin = says "mac darwin";
    };
  };
  passing = (flake kept).configurations;
  inherit (flake kept) outputs;
  # platform `system` の checks のうち、構成を build するものの名前。
  checks =
    system:
    lib.filter (lib.hasPrefix "build-") (
      lib.attrNames (
        outputs.checks {
          stdenv.hostPlatform = {
            inherit system;
            isLinux = lib.hasSuffix "-linux" system;
          };
        }
      )
    );
  system = passing.nixos.linux--deployment-ready;
  # 構成 `configuration` に届いた module。名前の順に並べる。
  seen = configuration: lib.naturalSort configuration.dotfiles.base.b.seen;

  # `kept` の Host の 1 つを、既定の session を持たないものにしたもの。
  withoutDefault = flake (
    kept
    // {
      "layers/hosts/mac/interface.nix" = lib.recursiveUpdate kept."layers/hosts/mac/interface.nix" {
        layers.hosts.mac.interface.runtime.sessions = [ "tty" ];
      };
    }
  );
  # `configurations` の class ごとの、Host の名前だけを挙げた人が指す構成の
  # 名前。
  defaults = lib.mapAttrs (
    _: configurations:
    lib.attrNames (lib.filterAttrs (_: one: lib.all lib.id (lib.attrValues one.default)) configurations)
  );

  # `kept` の Host に、誤りを入れたもの。順に、評価できない `interface`、
  # 評価できない class の file。
  brokenInterface = flake (
    kept // { "layers/hosts/mac/interface.nix" = throw "a file that does not evaluate"; }
  );
  brokenClass = flake (
    kept // { "layers/hosts/linux/nixos.nix" = throw "a file that does not evaluate"; }
  );
  # `kept` に `files` を加えると、Home の構成が止まる Host。
  stoppedBy =
    files:
    lib.unique (
      map (one: one.identity.host) (
        lib.filter (one: !evaluates (seen one.configuration)) (
          lib.attrValues (flake (kept // files)).configurations.home
        )
      )
    );
in
# 3：仕組みは、Host から構成を作る。Home は account・theme・session の
# 組ごとに、system は deployment・theme・session の組ごとに 1 つ。
# theme と session が名前に入るのは、Host がそれを 2 つ以上持つときだけ。
assert expect "the names of the configurations" (lib.mapAttrs (_: lib.attrNames) passing) {
  home = [
    "linux--account-a"
    "linux--account-b"
    "mac--account-a--theme-dark--session-gui"
    "mac--account-a--theme-dark--session-tty"
    "mac--account-a--theme-light--session-gui"
    "mac--account-a--theme-light--session-tty"
  ];
  nixos = [
    "linux--deployment-pending"
    "linux--deployment-ready"
  ];
  darwin = [
    "mac--deployment-native--theme-dark--session-gui"
    "mac--deployment-native--theme-dark--session-tty"
    "mac--deployment-native--theme-light--session-gui"
    "mac--deployment-native--theme-light--session-tty"
  ];
};
# 3：仕組みは、Host の既定の account（か deployment）と theme と session の
# 構成に、印を付ける。deployment が 2 つ以上あるのに、既定を決めていない
# Host には、既定の deployment がない。どの Host にも共通の既定の session を
# 持たない Host では、最初の session が既定になる。
assert expect "the default configurations" (defaults passing) {
  home = [
    "linux--account-b"
    "mac--account-a--theme-light--session-gui"
  ];
  nixos = [ ];
  darwin = [ "mac--deployment-native--theme-light--session-gui" ];
};
assert expect "the marks of a system" passing.nixos.linux--deployment-ready.default {
  deployment = false;
  theme = true;
  session = true;
};
assert expect "the default configurations without the default session"
  (defaults withoutDefault.configurations).darwin
  [ "mac--deployment-native--theme-light" ];
# 3：仕組みは、構成を見分ける値を、`identity` の entry に書く。
# system に埋め込まれた Home は、その account の Home と同じ値を持つ。
assert expect "the identity of a system" system.configuration.dotfiles.base.identity {
  name = "linux--deployment-ready";
  host = "linux";
  deployment = "ready";
  account = "b";
  targets = [
    "home"
    "nixos"
  ];
  runtime = {
    theme = "light";
    session = "gui";
  };
};
assert expect "the identity of a Home"
  passing.home.mac--account-a--theme-dark--session-tty.configuration.dotfiles.base.identity
  {
    name = "mac--account-a--theme-dark--session-tty";
    host = "mac";
    deployment = null;
    account = "a";
    targets = [
      "darwin"
      "home"
    ];
    runtime = {
      theme = "dark";
      session = "tty";
    };
  };
assert expect "the Homes in a system"
  (lib.mapAttrs (_: home: home.dotfiles.base.identity) system.configuration.home-manager.users)
  {
    a = passing.home.linux--account-a.identity;
    b = passing.home.linux--account-b.identity;
  };
# 3・4.5：構成は、自分の Host と、下の層の単位の、class の module と
# `common` の module を持つ。構成を作るのは class の input で、
# platform は Host のもの。
assert expect "the modules of a NixOS system" (seen system.configuration) [
  "base common"
  "base nixos"
  "linux common"
  "linux nixos"
];
assert expect "the modules of a Home in a system" (seen system.configuration.home-manager.users.a) [
  "base common"
  "linux common"
  "linux home"
];
assert expect "the modules of a Home" (seen passing.home.linux--account-a.configuration) [
  "base common"
  "linux common"
  "linux home"
];
assert expect "the modules of a nix-darwin system"
  (seen passing.darwin.mac--deployment-native--theme-dark--session-gui.configuration)
  [
    "base common"
    "mac darwin"
  ];
assert expect "what makes the configurations"
  (lib.mapAttrs (
    _: configurations: lib.unique (map (one: one.configuration.made) (lib.attrValues configurations))
  ) passing)
  {
    home = [
      "a Home on x86_64-linux"
      "a Home on aarch64-darwin"
    ];
    nixos = [ "NixOS on x86_64-linux" ];
    darwin = [ "nix-darwin on aarch64-darwin" ];
  };
# NixOS の system は、deployment の報告があれば、評価できる。ほかの構成には、
# 報告が要らない。
assert expect "the configurations that are not ready"
  (lib.mapAttrs (
    _: configurations: lib.attrNames (lib.filterAttrs (_: one: !one.ready) configurations)
  ) passing)
  {
    home = [ ];
    nixos = [ "linux--deployment-pending" ];
    darwin = [ ];
  };
assert expect "where the report of a deployment goes" passing.nixos.linux--deployment-pending.report
  "nix/layers/hosts/linux/deployments/pending/facter.json";
# 3・4.1：flake の出力には、評価できる構成と、それを build する check が入る。
# check は、構成の platform に入る。
assert expect "the outputs of the configurations" (lib.mapAttrs (_: lib.attrNames) outputs.flake) {
  homeConfigurations = lib.attrNames passing.home;
  nixosConfigurations = [ "linux--deployment-ready" ];
  darwinConfigurations = lib.attrNames passing.darwin;
};
assert expect "the checks of the configurations on Linux" (checks "x86_64-linux") [
  "build-home-linux--account-a"
  "build-home-linux--account-b"
  "build-nixos-linux--deployment-ready"
];
assert expect "the checks of the configurations on another platform" (checks "aarch64-linux") [ ];
assert expect "the number of the checks of the configurations on Darwin" (lib.length (
  checks "aarch64-darwin"
)) 8;
# 4.3：Host の `interface` の誤りは、それをもとに作る、構成の一覧だけを
# 止める。出力の名前は Host から作らないので、ほかの出力は評価できる。
assert !evaluates (lib.attrNames brokenInterface.configurations.home);
assert expect "the outputs of the flake with an error in a Host"
  (lib.attrNames brokenInterface.outputs.flake)
  (lib.attrNames outputs.flake);
assert evaluates brokenInterface.layers.hosts.linux.interface;
assert evaluates (lib.length brokenInterface.layers.base.b.common);
assert evaluates brokenInterface.library.shared;
# 4.3：Host の class の file の誤りは、その file を読む構成だけを止める。
assert expect "the systems of a Host with an error" (lib.attrNames brokenClass.configurations.nixos)
  [
    "linux--deployment-pending"
    "linux--deployment-ready"
  ];
assert !evaluates (seen brokenClass.configurations.nixos.linux--deployment-ready.configuration);
assert evaluates (seen brokenClass.configurations.home.linux--account-a.configuration);
# 4.1・4.2：Home Manager は、入れ子の構成の assertion を調べない。だから、
# 仕組みが、Home の assertion に並べる。
assert expect "the assertions of a nested configuration of a Home"
  (map (assertion: assertion.message) (
    lib.filter (assertion: !assertion.assertion)
      (flake (
        kept
        // {
          "layers/base/b/home.nix" = {
            layers.base.b.home.specialisation.n.configuration.dotfiles.hosts.linux = { };
          };
        }
      )).configurations.home.linux--account-a.configuration.assertions
  ))
  [
    "specialisation.n: nix/layers/base/b/home.nix writes `dotfiles.hosts.linux`, but a module of a unit writes only its own entry, `dotfiles.base.b`, the entries of the layers below its own, and, in a Program or base, the upstream options (nix/loader/default.nix 4.1 and 4.2)."
  ];
# 4.1・4.3：Host の file のうち、どの構成も読まないものは、黙って捨てられずに、
# その Host の構成だけを止める。`targets` のどれも読まない class の file と、
# 単位の option をどれも指さない file がある。
assert expect "the Host that stops on a class that none of its targets reads" (stoppedBy {
  "layers/hosts/linux/darwin.nix" = {
    layers.hosts.linux.darwin = { };
  };
}) [ "linux" ];
assert expect "the Host that stops on a file that names no option" (stoppedBy {
  "layers/hosts/linux/hardware-configuration.nix" = { };
}) [ "linux" ];
true
