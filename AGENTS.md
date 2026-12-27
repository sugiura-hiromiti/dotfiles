# Repository instructions

- Use `nix flake check --no-update-lock-file path:.` for repository verification.
  Run it without `--no-build` so the registered checks execute.
- Keep Linux CI's existing evaluation plus non-VM build scope.
- If command execution fails and the repository has `flake.nix` at its root,
  retry using Nix's devshell or `direnv exec .`.
- Prefer Jujutsu (`jj`) over Git when the repository is managed with Jujutsu.
- Use Serena when available. Ask for clarification if anything is unclear.
- Hand-write tests only for meta code: configuration assembly, layer
  restrictions, the request table, contribution and Provider tables,
  CI generation, apps, and the installer. Give them fake inputs and include
  cases that must fail.
- Do not hand-write tests or assertions that check option values of
  Features, Programs, Hosts, or base settings. The structure that meta code
  enforces, checks over every real configuration, and tests that run
  something (VM tests, scripts against fake commands) cover them. Only
  combinations that real configurations use are guaranteed.
- If structure cannot enforce a property, propose a mechanism and ask before
  adding a test.
- Verify a structure-only change by comparing the drvPath of every
  configuration before and after it, and explain every difference.
  `nix run --no-update-lock-file path:.#drv-paths` lists them, one
  `<kind>/<name> <drvPath>` line each. Save the listings before and after the
  change outside the repository and `diff` them. Explain a configuration that
  differs by running `nix-diff` on its two drvPaths; when several differ for
  one cause, one configuration per kind (home, nixos, darwin) and system is
  enough:

  ```sh
  nix shell --inputs-from path:. nixpkgs#nix-diff -c nix-diff <old drvPath> <new drvPath>
  ```

  If garbage collection removed the old `.drv`, run the app at the old
  revision again to recreate it:

  ```sh
  nix run --no-update-lock-file \
    "git+file://$PWD?rev=$(jj log --no-graph -r <revision> -T commit_id)#drv-paths" >/dev/null
  ```
- Remove a test or assertion only in the change that adds the structure
  replacing it. Show once that a violation fails to evaluate, and do not keep
  that demonstration as a test. When a value change breaks an assertion that
  only repeats that value, delete the assertion instead of updating it.
- Avoid shell scripts. Express configuration and logic with Nix options,
  upstream modules, and packages. Write a script only where a program takes
  a command, and build it with `writeShellApplication`.
- The repository is moving to the structure in `docs/flake-modules.md`. For
  structure, that document takes precedence over the existing code and tests;
  read it before changing structure. Until `nix/layers/` exists, add new units
  in the current structure; after that, follow the document. Remove this item
  together with that document.
- The layer rules are in the header comments of `nix/loader/layers.nix` (the
  files of `nix/layers/`) and `nix/loader/configuration.nix` (their modules in
  a configuration).
- Put a temporary measure in an exception, `nix/exception/<name>/` (the header
  comment of `nix/loader/exception.nix`), not in the body with a TODO comment.
  The user decides whether to add or extend an exception. When an evaluation
  stops at one past its `reviewBy`, report it to the user; do not extend it
  or make it anew on your own.
