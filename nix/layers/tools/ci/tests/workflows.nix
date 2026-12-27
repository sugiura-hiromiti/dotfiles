# workflow が、偽の構成について何を動かすか。
{ lib, config }:
let
  # `configurations` のための workflow。偽の `nixVersionFor` は、
  # 尋ねられた platform の名前が入った version を返す。Nix を入れる step を
  # 見れば、どの platform の Nix を入れるかが分かる。
  workflowsFor =
    configurations:
    (config.layers.tools.ci.values.workflows {
      inherit configurations;
      nixVersionFor = system: "fake-${system}";
    }).workflows;

  # `system` で動く偽の Host の、`class` の構成。仕組みが道具に渡すのと同じく
  # 名前で引き、workflow が読むものだけを持つ。`defaults` は、
  # それぞれの名前について、どの値が Host の既定かを書く。
  ofHost =
    class: host: system:
    lib.mapAttrs (
      name: default: {
        identity = { inherit host; };
        inherit system default;
        check = "build-${class}-${name}";
      }
    );
  chosen = {
    deployment = true;
    theme = true;
    session = true;
  };
  chosenHome = {
    account = true;
    theme = true;
    session = true;
  };
  linuxHomes = ofHost "home" "linux-box" "aarch64-linux" { linux-box-a = chosenHome; };
  # 2 つの Host に、nix-darwin の system がある。どの値も既定の構成のうち、
  # 名前の順で最初のものが代表になり、その platform を使う。ほかの Host の
  # Home は build しない。
  workflows = workflowsFor {
    nixos = ofHost "nixos" "linux-box" "aarch64-linux" { linux-box-vm = chosen; };
    darwin =
      ofHost "darwin" "mac-a" "x86_64-darwin" {
        mac-a-dark = chosen // {
          theme = false;
        };
        mac-a-light = chosen;
        mac-a-lab = chosen // {
          deployment = false;
        };
      }
      // ofHost "darwin" "mac-b" "aarch64-darwin" { mac-b-light = chosen; };
    home =
      linuxHomes
      // ofHost "home" "mac-a" "x86_64-darwin" {
        mac-a-guest = chosenHome // {
          account = false;
        };
        mac-a-me = chosenHome;
        mac-a-me-tty = chosenHome // {
          session = false;
        };
      }
      // ofHost "home" "mac-b" "aarch64-darwin" { mac-b-me = chosenHome; };
  };
  ci = workflows.".github/workflows/ci.yml".jobs;
  fullBuild = workflows.".github/workflows/full-build.yml".jobs;
  fails = value: !(builtins.tryEval (builtins.deepSeq value true)).success;

  # job の、Nix を入れる step ごとの、installer の URL。
  installs =
    job:
    map (step: step."with".install_url or null) (
      lib.filter (step: lib.hasPrefix "cachix/install-nix-action@" (step.uses or "")) job.steps
    );
  release = system: [ "https://releases.nixos.org/nix/nix-fake-${system}/install" ];
  # job が何をするか。どこで動き、どの job を待ち、何を次に渡すかと、
  # matrix と、入れる Nix と、command。
  shape = job: {
    inherit (job) runs-on;
    needs = job.needs or [ ];
    outputs = job.outputs or { };
    strategy = job.strategy or null;
    nix = installs job;
    steps = map (step: removeAttrs step [ "name" ]) (lib.filter (step: step ? run) job.steps);
  };
  matrix = attr: {
    fail-fast = false;
    matrix = { inherit attr; };
  };
  # matrix の attribute 1 つのための、job の command。
  forAttr = command: {
    env.ATTR = "\${{ matrix.attr }}";
    run = ''${command} ".#$ATTR"'';
  };
  build = forAttr "nix build --no-update-lock-file --print-build-logs";
  # 1 つの platform の job。list の job が、`system` の job を flake から
  # 読む。build と evaluate は、その 1 つずつを、別々の job で動かす。
  platformJobs =
    platform: runs-on: system:
    let
      list = "${platform}-list";
      listed = kind: "\${{ fromJSON(needs.${list}.outputs.jobs).${kind} }}";
    in
    {
      ${list} = {
        inherit runs-on;
        needs = [ ];
        outputs.jobs = "\${{ steps.list.outputs.jobs }}";
        strategy = null;
        nix = release system;
        steps = [
          {
            id = "list";
            run = ''
              jobs=$(nix eval --no-update-lock-file --json .#ciJobs.${system})
              echo "jobs=$jobs" >> "$GITHUB_OUTPUT"
            '';
          }
        ];
      };
      "${platform}-build" = {
        inherit runs-on;
        needs = [ list ];
        outputs = { };
        strategy = matrix (listed "build");
        nix = release system;
        steps = [ build ];
      };
      "${platform}-evaluate" = {
        inherit runs-on;
        needs = [ list ];
        outputs = { };
        strategy = matrix (listed "evaluate");
        nix = release system;
        steps = [ (forAttr "nix eval --no-update-lock-file --raw") ];
      };
    };
  linuxJobs = platformJobs "linux" "ubuntu-24.04-arm" "aarch64-linux";
  # `ci.yml` が、Linux の job のほかに動かす job。
  ciOnlyJobs = {
    darwin-build = {
      runs-on = "macos-latest";
      needs = [ ];
      outputs = { };
      strategy = matrix [
        "checks.x86_64-darwin.build-darwin-mac-a-light"
        "checks.x86_64-darwin.build-home-mac-a-me"
      ];
      nix = release "x86_64-darwin";
      steps = [ build ];
    };
    generated-workflows = {
      runs-on = "ubuntu-24.04-arm";
      needs = [ ];
      outputs = { };
      strategy = null;
      nix = release "aarch64-linux";
      steps = [
        {
          run = ''
            nix run --no-update-lock-file .#render-workflows
            git diff --exit-code -- .github/workflows
          '';
        }
      ];
    };
  };
  hasThemeCache =
    job:
    let
      install = builtins.elemAt job.steps 1;
      nixConfig = install."with".extra_nix_config or "";
    in
    lib.hasInfix "extra-substituters = https://catppuccin.cachix.org" nixConfig
    && lib.hasInfix "extra-trusted-public-keys = catppuccin.cachix.org-1:noG/4HkbhJb+lUAdKrph6LaozJvAeEEZj4N732IysmU=" nixConfig;
in
{
  layers.tools.ci.tests.workflows =
    # push と pull request では、CI は、`aarch64-linux` の Linux の job を
    # 動かし、代表と、その Host の既定の Home を build し、
    # 生成した workflow を確かめる。
    assert lib.mapAttrs (_: shape) ci == linuxJobs // ciOnlyJobs;
    # full build は、代表の platform の Darwin の job も動かす。
    assert
      lib.mapAttrs (_: shape) fullBuild
      == linuxJobs // platformJobs "darwin" "macos-latest" "x86_64-darwin";
    assert lib.all hasThemeCache (
      lib.filter (job: job.runs-on == "ubuntu-24.04-arm") (lib.attrValues ci ++ lib.attrValues fullBuild)
    );
    # どの値も既定の nix-darwin の構成がないと、Darwin の job の評価が止まる。
    assert lib.all fails (
      lib.concatMap
        (
          darwin:
          map (workflow: workflow.jobs.darwin-build) (
            lib.attrValues (workflowsFor {
              inherit darwin;
              home = linuxHomes;
              nixos = { };
            })
          )
        )
        [
          { }
          (ofHost "darwin" "mac" "aarch64-darwin" {
            mac-lab = chosen // {
              deployment = false;
            };
          })
        ]
    );
    pkgs: pkgs.runCommandLocal "ci-workflows-test" { } ''touch "$out"'';
}
