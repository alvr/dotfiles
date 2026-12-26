{
  graphify,
  python3Packages,
}:
graphify.overridePythonAttrs (old: {
  propagatedBuildInputs =
    (old.propagatedBuildInputs or [ ])
    ++ (with python3Packages; [
      anyio
      mcp
      starlette
    ]);
  passthru = (old.passthru or { }) // {
    updateScript = null;
  };
})
