{ inputs, lib, ... }:
let
  skillInputs = lib.filterAttrs (name: _: lib.hasPrefix "skills-" name) inputs;
in
{
  flake.modules.homeManager.ai-skills =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      flatSkills = pkgs.runCommandLocal "agent-skills-flat" { } ''
        mkdir -p $out

        find -L ${config.programs.agent-skills.bundlePath} \
          -path '*/.system' -prune -o -name SKILL.md -print0 |
          while IFS= read -r -d "" skill; do
            path=$(dirname "$skill")
            name=$(basename "$path")

            if [ -e "$out/$name" ]; then
              echo "agent-skills: duplicate skill name '$name' ($path)" >&2
              exit 1
            fi

            ln -s "$(realpath "$path")" "$out/$name"
          done
      '';
    in
    {
      imports = [ inputs.agent-skills.homeManagerModules.default ];

      programs.agent-skills = {
        enable = true;

        sources = lib.mapAttrs' (
          name: source:
          lib.nameValuePair (lib.removePrefix "skills-" name) {
            path = source;
            subdir = if builtins.pathExists "${source}/skills" then "skills" else ".";
            idPrefix = lib.removePrefix "skills-" name;
          }
        ) skillInputs;

        skills.enableAll = true;

        targets.agents = {
          enable = true;
          dest = ".agents/skills";
          structure = "link";
        };
      };

      home.file.".agents/skills" = lib.mkForce {
        source = flatSkills;
        recursive = true;
        force = true;
      };
    };
}
