{
  lib,
  runtimeContexts,
}:
let
  getRuntimeContext =
    kind: name: contexts:
    assert lib.assertMsg (builtins.hasAttr name contexts) "Unknown runtime ${kind}: ${name}";
    contexts.${name};
  mkRuntimeContext =
    themeName: sessionName:
    let
      themeContext = getRuntimeContext "theme" themeName runtimeContexts.themes;
      sessionContext = getRuntimeContext "session" sessionName runtimeContexts.sessions;
    in
    {
      inherit (themeContext) theme;
      inherit (sessionContext) session;
      inherit themeName sessionName;
    };
  mkRuntimeContexts =
    runtime:
    lib.concatMap (
      themeName: map (sessionName: mkRuntimeContext themeName sessionName) runtime.sessions
    ) runtime.themes;
in
{
  inherit
    mkRuntimeContexts
    ;
}
