{ config, lib, ... }:
let
  pwd = builtins.getEnv "PWD";
in
{
  # Pure eval has no PWD for devenv's root assertion; "." keeps the project root
  # relative to the invoking directory, while devenv state stays in a writable
  # temp dir. Impure runs keep the real cwd.
  devenv.root = lib.mkOverride 900 (if pwd != "" then pwd else ".");
  devenv.dotfile = lib.mkOverride 900 (
    if pwd != "" then pwd + "/.devenv" else "/tmp/devenv-${config.name}/.devenv"
  );

  # The flake module forces evaluation of every container output; we ship none.
  containers = lib.mkForce { };

  # Startup tasks need the relative root above; interactive commands get the real one.
  enterShell = lib.mkAfter ''
    export DEVENV_ROOT="$(git -C "$PWD" rev-parse --show-toplevel 2>/dev/null || pwd)"
  '';
}
