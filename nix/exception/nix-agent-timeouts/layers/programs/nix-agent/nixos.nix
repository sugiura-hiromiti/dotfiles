{ lib, nix-agent, ... }:
{
  layers.programs.nix-agent.nixos =
    { pkgs, ... }:
    {
      programs.nix-agent.package = lib.mkForce (
        nix-agent.packages.${pkgs.stdenv.hostPlatform.system}.default.overridePythonAttrs {
          disabledTests = [
            "test_job_timeout_records_failure_and_partial_log"
            "test_mcp_reconnect_retrieves_build_after_server_restart"
          ];
        }
      );
    };
}
