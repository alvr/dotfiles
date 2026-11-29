{
  config.flake.lib = {
    isDesktop = config: config.dot.host.role == "desktop";
    isServer = config: config.dot.host.role == "server";
  };
}
