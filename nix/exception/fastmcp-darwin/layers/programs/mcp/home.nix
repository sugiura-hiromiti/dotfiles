{ lib, ... }:
{
  nixpkgs.overlays = [
    (
      _: prev:
      lib.optionalAttrs prev.stdenv.hostPlatform.isDarwin {
        pythonPackagesExtensions = prev.pythonPackagesExtensions ++ [
          (_: python: {
            fastmcp = python.fastmcp.overridePythonAttrs (old: {
              disabledTests = old.disabledTests ++ [
                "test_rejects_unlisted_host_or_origin_for_open_session"
                "test_stateless_proxy"
              ];
            });
          })
        ];
      }
    )
  ];
}
