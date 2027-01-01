# 仕組みが Host から作る構成（`nix/loader/assembly.nix`）を、偽の file で試す。
# 通れば、`true` を返す。`kept` は、`default.nix` と同じ。
{
  lib,
  load,
  entriesOf,
  expect,
  evaluates,
  failed,
  nesting,
}:
let
  # どの構成も宣言するもの。
  declarations = {
    imports = [ nesting ];
    options.assertions = lib.mkOption { type = lib.types.listOf lib.types.raw; };
  };
  # input が構成の module から作るものの、偽物。どの関数が、どの
  # platform のために作ったかを残す。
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

  # Host か base の単位の module。構成がこの module を持つことを、`b` の
  # entry に残す。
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
  brokenInterface = flake (kept // { "layers/hosts/mac/interface.nix" = throw "評価できない file"; });
  brokenClass = flake (kept // { "layers/hosts/linux/nixos.nix" = throw "評価できない file"; });
  # `files` の Host `linux` が、class `choosing` の file で Feature `f` を選び、
  # `f` が、class `requesting` の file で、class `given` の module を持つ
  # Program `p` を要求するときの、system の失敗する assertion。
  requested =
    {
      choosing ? "common",
      requesting,
      given ? [
        "home"
        "nixos"
      ],
      files ? kept,
    }:
    failed
      (flake (
        files
        // {
          "layers/hosts/linux/${choosing}.nix" = {
            layers.hosts.linux.${choosing}.dotfiles.features.f.enable = true;
          };
          "layers/features/f/${requesting}.nix" = {
            layers.features.f.${requesting}.dotfiles.features.f.requests.p = "偽の理由";
          };
        }
        // lib.listToAttrs (
          map (
            class: lib.nameValuePair "layers/programs/p/${class}.nix" { layers.programs.p.${class} = { }; }
          ) given
        )
      )).configurations.nixos.linux--deployment-ready.configuration;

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
# 3：theme と session が名前に入るのは、Host がそれを 2 つ以上持つときだけ。
assert expect "構成の名前" (lib.mapAttrs (_: lib.attrNames) passing) {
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
# 3：deployment が 2 つ以上あるのに、既定を決めていない Host には、既定の
# deployment がない。どの Host にも共通の既定の session を持たない Host では、
# 最初の session が既定になる。
assert expect "既定の構成" (defaults passing) {
  home = [
    "linux--account-b"
    "mac--account-a--theme-light--session-gui"
  ];
  nixos = [ ];
  darwin = [ "mac--deployment-native--theme-light--session-gui" ];
};
assert expect "system の、既定の印" passing.nixos.linux--deployment-ready.default {
  deployment = false;
  theme = true;
  session = true;
};
assert expect "既定の session を持たない Host の、既定の構成" (defaults withoutDefault.configurations).darwin [
  "mac--deployment-native--theme-light"
];
# 3：system に埋め込まれた Home は、その account の Home と同じ `identity` を
# 持つ。
assert expect "system の identity" system.configuration.dotfiles.base.identity {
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
assert expect "Home の identity"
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
assert expect "system の中の Home"
  (lib.mapAttrs (_: home: home.dotfiles.base.identity) system.configuration.home-manager.users)
  {
    a = passing.home.linux--account-a.identity;
    b = passing.home.linux--account-b.identity;
  };
# 3・4.5：構成は、自分の Host と、下の層の単位の、class と `common` の module を
# 持つ。
assert expect "NixOS の system の module" (seen system.configuration) [
  "base common"
  "base nixos"
  "linux common"
  "linux nixos"
];
assert expect "system の中の Home の module" (seen system.configuration.home-manager.users.a) [
  "base common"
  "linux common"
  "linux home"
];
assert expect "Home の module" (seen passing.home.linux--account-a.configuration) [
  "base common"
  "linux common"
  "linux home"
];
assert expect "nix-darwin の system の module"
  (seen passing.darwin.mac--deployment-native--theme-dark--session-gui.configuration)
  [
    "base common"
    "mac darwin"
  ];
assert expect "構成を作るもの"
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
# deployment の報告が要るのは、NixOS の system だけ。
assert expect "まだ評価できない構成"
  (lib.mapAttrs (
    _: configurations: lib.attrNames (lib.filterAttrs (_: one: !one.ready) configurations)
  ) passing)
  {
    home = [ ];
    nixos = [ "linux--deployment-pending" ];
    darwin = [ ];
  };
assert expect "deployment の報告の path" passing.nixos.linux--deployment-pending.report
  "nix/layers/hosts/linux/deployments/pending/facter.json";
# 3・4.1：flake の出力には、評価できる構成と、それを build する check が入る。
assert expect "構成の出力" (lib.mapAttrs (_: lib.attrNames) outputs.flake) {
  homeConfigurations = lib.attrNames passing.home;
  nixosConfigurations = [ "linux--deployment-ready" ];
  darwinConfigurations = lib.attrNames passing.darwin;
};
assert expect "Linux の、構成の check" (checks "x86_64-linux") [
  "build-home-linux--account-a"
  "build-home-linux--account-b"
  "build-nixos-linux--deployment-ready"
];
assert expect "構成のない platform の、構成の check" (checks "aarch64-linux") [ ];
assert expect "Darwin の、構成の check の数" (lib.length (checks "aarch64-darwin")) 8;
# 4.3：Host の `interface` の誤りは、それをもとに作る、構成の一覧だけを止める。
assert !evaluates (lib.attrNames brokenInterface.configurations.home);
assert expect "Host に誤りがあるときの、出力の名前" (lib.attrNames brokenInterface.outputs.flake) (
  lib.attrNames outputs.flake
);
assert evaluates brokenInterface.layers.hosts.linux.interface;
assert evaluates (lib.length brokenInterface.layers.base.b.common);
assert evaluates brokenInterface.library.shared;
# 4.3：Host の class の file の誤りは、その file を読む構成だけを止める。
assert expect "誤りのある Host の system" (lib.attrNames brokenClass.configurations.nixos) [
  "linux--deployment-pending"
  "linux--deployment-ready"
];
assert !evaluates (seen brokenClass.configurations.nixos.linux--deployment-ready.configuration);
assert evaluates (seen brokenClass.configurations.home.linux--account-a.configuration);
# 4.1・4.2：入れ子の構成の assertion を、Home の assertion に並べる。
assert expect "Home の、入れ子の構成の assertion" (failed
  (flake (
    kept
    // {
      "layers/base/b/home.nix" = {
        layers.base.b.home.specialisation.n.configuration.dotfiles.hosts.linux = { };
      };
    }
  )).configurations.home.linux--account-a.configuration
) [ "specialisation.n: nix/layers/base/b/home.nix が `dotfiles.hosts.linux` を書いている" ];
# 4.2：system と、その中の Home の、両方に module を持つ単位が、片方でだけ
# 効くと、止まる。要求が片方の class にだけ届いたときも、Host が片方の class の
# file でだけ選んだときも、同じ。
assert expect "要求を書いた class ごとの、片方でだけ効く単位"
  (lib.genAttrs [ "common" "home" "nixos" ] (requesting: requested { inherit requesting; }))
  {
    common = [ ];
    home = [
      "dotfiles.programs.p は、system と、その中の Home の、片方でしか効いていない（Home の a・b だけ）"
    ];
    nixos = [
      "dotfiles.programs.p は、system と、その中の Home の、片方でしか効いていない（system だけ）"
    ];
  };
assert expect "Host が Home の file でだけ選んだ、片方でだけ効く単位"
  (requested {
    choosing = "home";
    requesting = "common";
  })
  [
    "dotfiles.features.f は、system と、その中の Home の、片方でしか効いていない（Home の a・b だけ）"
    "dotfiles.programs.p は、system と、その中の Home の、片方でしか効いていない（Home の a・b だけ）"
  ];
# 片方にだけ module を持つ単位は、片方でだけ効いてよい。
assert expect "片方の class にだけ module を持つ単位"
  (lib.genAttrs [ "home" "nixos" ] (
    class:
    requested {
      choosing = class;
      requesting = class;
      given = [ class ];
    }
  ))
  {
    home = [ ];
    nixos = [ ];
  };
# system の単位は、どれかの account の Home が使えばよい。
assert expect "1 つの account だけが使う単位" (requested {
  requesting = "nixos";
  files = kept // {
    "layers/hosts/linux/home.nix" = {
      layers.hosts.linux.home =
        { config, ... }:
        {
          dotfiles.programs.p.enable = config.dotfiles.base.identity.account == "a";
        };
    };
  };
}) [ ];
# Home のない Host の system には、比べる相手がない。
assert expect "Home のない Host の単位" (requested {
  requesting = "nixos";
  files = removeAttrs kept [ "layers/hosts/linux/home.nix" ] // {
    "layers/hosts/linux/interface.nix" = lib.recursiveUpdate kept."layers/hosts/linux/interface.nix" {
      layers.hosts.linux.interface.targets = [ "nixos" ];
    };
  };
}) [ ];
# 4.1・4.3：Host の file のうち、どの構成も読まないものは、その Host の
# 構成だけを止める。
assert expect "どの target も読まない class で止まる Host" (stoppedBy {
  "layers/hosts/linux/darwin.nix" = {
    layers.hosts.linux.darwin = { };
  };
}) [ "linux" ];
assert expect "option を指さない file で止まる Host" (stoppedBy {
  "layers/hosts/linux/hardware-configuration.nix" = { };
}) [ "linux" ];
true
