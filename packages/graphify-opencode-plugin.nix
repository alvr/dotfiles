{
  graphify,
  runCommandLocal,
}:
runCommandLocal "graphify-opencode-plugin-${graphify.version}" { } ''
  export HOME=$TMPDIR
  ${graphify}/bin/graphify install --platform opencode >/dev/null
  install -Dm644 $HOME/.config/opencode/plugins/graphify.js $out/graphify.js
''
