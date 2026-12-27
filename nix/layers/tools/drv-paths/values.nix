# app の script。仕組みが持つ形（`nix/loader/assembly.nix`）の
# `configurations` のうち、評価できるものすべての drvPath を、`source` にある
# flake から並べる。2 つの一覧を比べると、構造だけの変更が何を変えたかが
# 分かる。
{ lib }:
{
  layers.tools.drv-paths.values.script =
    pkgs:
    {
      source,
      configurations,
      nixEvalJobs ? lib.getExe pkgs.nix-eval-jobs,
    }:
    let
      # 評価できる構成のそれぞれについての、`each class name one`。
      eachReady =
        each:
        lib.concatLists (
          lib.mapAttrsToList (
            class: ones: lib.mapAttrsToList (each class) (lib.filterAttrs (_: one: one.ready) ones)
          ) configurations
        );
      attribute = lib.concatMapStringsSep "." lib.strings.escapeNixIdentifier;
      declaredNames = eachReady (
        class: name: _:
        "${class}/${name}"
      );
      # 構成 1 つごとの、`<class>.<名前> = <それを build する derivation>;`。
      derivations = eachReady (
        class: name: one:
        "${class}.${attribute [ name ]} = flake.${attribute one.attrPath};"
      );
      expression = ''let flake = builtins.getFlake "path:${source}"; in { ${lib.concatStringsSep " " derivations} }'';
    in
    pkgs.writeShellApplication {
      name = "dotfiles-drv-paths";
      runtimeInputs = [
        pkgs.coreutils
        pkgs.jq
      ];
      text = ''
        results=$(mktemp)
        trap 'rm -f "$results"' EXIT

        # One worker under a 6 GiB budget. When a job pushes the worker past
        # it, nix-eval-jobs kills the worker and evaluates the job again in a
        # new one; a configuration that needs more on its own fails. The
        # heaviest needs about 4.5 GiB.
        status=0
        ${nixEvalJobs} --impure --force-recurse --workers 1 --max-memory-size 6144 \
          --expr ${lib.escapeShellArg expression} >"$results" || status=$?
        if [ "$status" -ne 0 ]; then
          echo "drv-paths: nix-eval-jobs failed with exit status $status" >&2
          exit 1
        fi

        problems=$(
          jq --raw-output --null-input \
            --slurpfile results "$results" \
            --argjson declared ${lib.escapeShellArg (builtins.toJSON declaredNames)} \
            '
              ($results | map(.attrPath | join("/"))) as $evaluated
              | ($results[] | select(has("error"))
                  | "drv-paths: \(.attrPath | join("/")): evaluation failed:\n\(.error)"),
                ($declared - $evaluated | .[] | "drv-paths: \(.): missing from the evaluation"),
                ($evaluated - $declared | .[] | "drv-paths: \(.): not a configuration of the flake")
            '
        )
        if [ -n "$problems" ]; then
          printf '%s\n' "$problems" >&2
          exit 1
        fi

        jq --raw-output --slurp 'map("\(.attrPath | join("/")) \(.drvPath)") | sort | .[]' "$results"
      '';
    };
}
