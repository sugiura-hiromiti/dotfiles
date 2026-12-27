# flake の platform ごとの job。workflow は、これを実行のときに読む。
# だから、新しい check には、workflow を変えなくても job ができる。
{
  lib,
  config,
  outputs,
}:
{
  layers.tools.ci.outputs.ciJobs = lib.genAttrs (lib.attrNames outputs.checks) (
    system: config.layers.tools.ci.values.jobs { inherit outputs system; }
  );
}
