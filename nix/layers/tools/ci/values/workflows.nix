# CI の workflow を、actions.nix が受け取る形で書いたもの。`ci.yml` は push と
# pull request で、`full-build.yml` は毎日動く。材料は、仕組みが持つ形
# （`nix/loader/assembly.nix`）の `configurations` と、platform の Nix の
# release の version を返す `nixVersionFor`。
{ lib }:
{
  layers.tools.ci.values.workflows =
    { configurations, nixVersionFor }:
    let
      linuxPlatform = "aarch64-linux";
      checkout = {
        uses = "actions/checkout@v6";
        "with".persist-credentials = false;
      };
      # `system` の構成と installer が使うのと同じ release の Nix を入れる。
      # CI は、同じ version で評価し、build する。
      installNix = system: {
        uses = "cachix/install-nix-action@v31";
        "with" = {
          install_url = "https://releases.nixos.org/nix/nix-${nixVersionFor system}/install";
          # ほかの architecture の NixOS の構成は、build しなくても、
          # 評価するだけで、build 済みの Catppuccin の theme が IFD で
          # 要ることがある。
          extra_nix_config = ''
            extra-substituters = https://catppuccin.cachix.org
            extra-trusted-public-keys = catppuccin.cachix.org-1:noG/4HkbhJb+lUAdKrph6LaozJvAeEEZj4N732IysmU=
          '';
        };
      };
      concurrency = {
        group = "\${{ github.workflow }}-\${{ github.ref }}";
        cancel-in-progress = true;
      };
      # `attrs` にある flake の attribute ごとに、job を 1 つ作る。
      # `attrs` は、list か、workflow の実行のときに list になる式。
      # どの job も、自分の attribute にだけ `command` を実行するので、
      # runner の memory には、1 つの評価だけが載る。
      matrixJob =
        {
          runs-on,
          system,
          attrs,
          name,
          command,
        }:
        {
          inherit runs-on;
          strategy = {
            fail-fast = false;
            matrix.attr = attrs;
          };
          steps = [
            checkout
            (installNix system)
            {
              inherit name;
              env.ATTR = "\${{ matrix.attr }}";
              run = ''${command} ".#$ATTR"'';
            }
          ];
        };
      buildJob =
        args:
        matrixJob (
          args
          // {
            name = "Build";
            command = "nix build --no-update-lock-file --print-build-logs";
          }
        );
      # 出力の `ciJobs` が `system` について挙げる job（`jobs.nix`）。
      # list の job は、workflow の実行のときにそれを読み、1 つずつ別の job に
      # 渡す。だから、新しい check には、ここを変えなくても job ができる。
      platformJobs =
        {
          platform,
          runs-on,
          system,
        }:
        let
          list = "${platform}-list";
          listed = kind: "\${{ fromJSON(needs.${list}.outputs.jobs).${kind} }}";
        in
        {
          ${list} = {
            inherit runs-on;
            outputs.jobs = "\${{ steps.list.outputs.jobs }}";
            steps = [
              checkout
              (installNix system)
              {
                id = "list";
                name = "List jobs";
                run = ''
                  jobs=$(nix eval --no-update-lock-file --json .#ciJobs.${system})
                  echo "jobs=$jobs" >> "$GITHUB_OUTPUT"
                '';
              }
            ];
          };
          "${platform}-build" =
            buildJob {
              inherit runs-on system;
              attrs = listed "build";
            }
            // {
              needs = [ list ];
            };
          "${platform}-evaluate" =
            matrixJob {
              inherit runs-on system;
              attrs = listed "evaluate";
              name = "Evaluate";
              command = "nix eval --no-update-lock-file --raw";
            }
            // {
              needs = [ list ];
            };
        };
      linuxJobs = platformJobs {
        platform = "linux";
        runs-on = "ubuntu-24.04-arm";
        system = linuxPlatform;
      };
      # class ごとの、どの値も Host の既定である構成。名前の順に並ぶ。
      # Host だけを名指す人が指すのは、これ。
      defaults = lib.mapAttrs (
        _: ones: lib.filter (one: lib.all lib.id (lib.attrValues one.default)) (lib.attrValues ones)
      ) configurations;
      # Darwin の job は、このうち最初の nix-darwin の system の platform で
      # 動く。push と pull request では、その system と、その Host の既定の
      # Home だけを build する。
      darwin =
        if defaults.darwin == [ ] then
          throw "The Darwin jobs of the CI run for a system of nix-darwin that is the default one of its Host, but there is none."
        else
          lib.head defaults.darwin;
      darwinHomes = lib.filter (home: home.identity.host == darwin.identity.host) defaults.home;
    in
    {
      useJJ = true;
      defaultValues.jobs.timeout-minutes = 120;
      workflows = {
        ".github/workflows/ci.yml" = {
          name = "CI";
          inherit concurrency;
          permissions.contents = "read";
          on = {
            push.branches = [ "main" ];
            pull_request = { };
            workflow_dispatch = { };
          };
          jobs = linuxJobs // {
            darwin-build = buildJob {
              runs-on = "macos-latest";
              inherit (darwin) system;
              attrs = map (one: "checks.${one.system}.${lib.strings.escapeNixIdentifier one.check}") (
                [ darwin ] ++ darwinHomes
              );
            };
            generated-workflows = {
              runs-on = "ubuntu-24.04-arm";
              steps = [
                checkout
                (installNix linuxPlatform)
                {
                  name = "Check generated workflows";
                  run = ''
                    nix run --no-update-lock-file .#render-workflows
                    git diff --exit-code -- .github/workflows
                  '';
                }
              ];
            };
          };
        };
        ".github/workflows/full-build.yml" = {
          name = "Full build";
          inherit concurrency;
          permissions.contents = "read";
          on = {
            schedule = [ { cron = "0 18 * * *"; } ];
            workflow_dispatch = { };
          };
          jobs =
            linuxJobs
            // platformJobs {
              platform = "darwin";
              runs-on = "macos-latest";
              inherit (darwin) system;
            };
        };
      };
    };
}
