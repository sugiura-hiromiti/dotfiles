{
  exception.nix-agent-timeouts = {
    reason = "nix-agent 0.14.0 の 2 つのテストは、時間の制限が短く、機器が遅いと落ちる（CI で時々）。`test_job_timeout_records_failure_and_partial_log` では、Python の script が起動して出力するまでが 0.3 秒、`test_mcp_reconnect_retrieves_build_after_server_restart` では、呼び出しのたびに起動し直す server の全体が 5 秒。package に binary cache がないので、system を build するどの機器も、これを動かす。最新の revision の 57b19ec7 にも、2 つともある（https://github.com/JEFF7712/nix-agent/issues/6）。機器の速さに左右されなくなったら、この exception を消す。";
    reviewBy = "20270331";
  };
}
