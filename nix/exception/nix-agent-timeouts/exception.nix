# nix-agent のテストのうち、時間の制限が短いものを 2 つ飛ばす。
{
  exception.nix-agent-timeouts = {
    reason = "Two tests of nix-agent 0.14.0 give a process a fixed time, and fail when the machine is slow, now and then in the CI: in `test_job_timeout_records_failure_and_partial_log`, a Python script has 0.3 seconds to start and to print, and in `test_mcp_reconnect_retrieves_build_after_server_restart`, a server that starts anew for each call has 5 seconds in all. The package has no binary cache, so every machine that builds the system runs them. The newest revision, 57b19ec7, still has both (https://github.com/JEFF7712/nix-agent/issues/6). Remove this exception when they no longer depend on the speed of the machine.";
    reviewBy = "20270331";
  };
}
