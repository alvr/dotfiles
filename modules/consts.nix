{
  config.flake.consts = {
    ai = {
      skills = [
        "android"
        "caveman"
        "kotlin"
        "mattpocock"
        "unslop"
      ];

      plugins = [
        "ponytail"
        "superpowers"
      ];
    };

    caches = {
      nixos = {
        url = "https://cache.nixos.org";
        key = "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY=";
      };
      nixCommunity = {
        url = "https://nix-community.cachix.org";
        key = "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs=";
      };
      chaotic = {
        url = "https://nyx-cache.chaotic.cx";
        key = "nyx-cache.chaotic.cx:dJxTrgMC3V3cFfyIiBQDQorG6k1LsqurH/srpMSq7qk=";
      };
      bootvine = {
        url = "https://wvhulle.cachix.org";
        key = "wvhulle.cachix.org-1:heXx8DZMiRsKUx6l1TxNoF+Nmtmz66QEdsonQzc1ir0=";
      };
      noctalia = {
        url = "https://noctalia.cachix.org";
        key = "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4=";
      };
      umbriel = {
        url = "https://umbriel.cachix.org";
        key = "umbriel.cachix.org-1:JfNq/2yg2S6D6z4Z2dVSZrZlDPQTKtexB6GAVLD98nw=";
      };
    };

    identity = {
      domain = "alvr.dev";
      user = {
        alias = "alvr";
        email = "alvaro@alvr.dev";
        name = "Álvaro Salcedo García";
      };
    };

    locale = {
      timeZone = "Europe/Madrid";
      defaultLocale = "es_ES.UTF-8";
      keyMap = "es";
    };

    paths.persistRoot = "/nix/persist";
  };
}
