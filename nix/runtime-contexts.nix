# The runtime contexts, which the base unit `identity` holds
# (`nix/layers/base/identity/values.nix`). The old assembly and its tests read
# them here, from the file, until the mechanism assembles the configurations
# (docs/flake-modules.md 5). Reading them through the layers would make the
# systems of the flake, and so the devShell and the formatter, wait for every
# file of `nix/layers/` (4.3).
(import ./layers/base/identity/values.nix).layers.base.identity.values.runtime
