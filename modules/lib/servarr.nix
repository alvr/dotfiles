{ inputs, ... }:
{
  config.flake.lib.mkArr =
    { name, port }:
    { config, lib, ... }:
    let
      domain = config.dot.host.network.domain;
      user = config.services.${name}.user;
      group = config.services.${name}.group;
      prometheus = config.services.prometheus.enable;

      sopsFile = "${inputs.secrets}/${config.dot.host.name}/services/${name}.yaml";
      oidcSecret = {
        inherit group sopsFile;
        owner = user;
        mode = "0400";
      };
    in
    {
      services = {
        ${name} = {
          enable = true;
          dataDir = "/var/lib/${name}";

          environmentFiles = [ config.sops.templates."${name}/oidc-env".path ];

          settings = {
            server = {
              inherit port;
              allowedHosts = lib.concatStringsSep "," [
                "${name}.${domain}"
                "localhost"
                "127.0.0.1"
              ];
            };

            auth = {
              method = "Oidc";
              required = "Enabled";
              oidcAuthority = "https://id.${domain}";
              oidcUserIdentifier = config.dot.host.user.email;
              oidcScopes = "openid profile email";
            };
          };
        };

        prometheus.exporters."exportarr-${name}" = lib.mkIf prometheus {
          enable = true;
          apiKeyFile = config.sops.secrets."${name}/api-key".path;
          port = port + 1;
          url = "http://localhost:${toString port}";
          inherit user group;
        };
      };

      dot = {
        services = {
          nginx.hosts = [
            {
              inherit port;
              subdomain = name;
              internal = true;
              config.locations."/".proxyWebsockets = true;
            }
          ];

          prometheus.scrape.${name} = lib.mkIf prometheus {
            inherit (config.services.prometheus.exporters."exportarr-${name}") port;
          };
        };

        system.persistence.directories = [
          {
            directory = "/var/lib/${name}";
            inherit user group;
            mode = "u=rwx,g=,o=";
          }
        ];
      };

      sops = {
        secrets =
          lib.genAttrs [
            "${name}/oidc/client-id"
            "${name}/oidc/client-secret"
          ] (_: oidcSecret)
          // lib.optionalAttrs prometheus {
            "${name}/api-key" = oidcSecret // {
              restartUnits = [ "prometheus-exportarr-${name}-exporter.service" ];
            };
          };

        templates."${name}/oidc-env" = {
          content = ''
            ${lib.toUpper name}__AUTH__OIDCCLIENTID=${config.sops.placeholder."${name}/oidc/client-id"}
            ${lib.toUpper name}__AUTH__OIDCCLIENTSECRET=${config.sops.placeholder."${name}/oidc/client-secret"}
          '';

          inherit group;
          owner = user;
          mode = "0400";
          restartUnits = [ "${name}.service" ];
        };
      };

      systemd.services."prometheus-exportarr-${name}-exporter" = lib.mkIf prometheus {
        requires = [
          "${name}.service"
          "prometheus.service"
        ];
        after = [
          "${name}.service"
          "prometheus.service"
        ];
      };

      systemd.tmpfiles.rules = [
        "d /var/lib/${name} 0700 ${user} ${group} -"
      ];

      users.groups.media = { };
      users.users.${name}.extraGroups = [ "media" ];
    };
}
