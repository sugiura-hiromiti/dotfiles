# The jobs of each platform of the flake, which the workflows read when they
# run, so that a new check gets a job without a change of the workflows.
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
