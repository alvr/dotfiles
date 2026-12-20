{ self, ... }:
{
  flake.modules.homeManager.ai = {
    imports = with self.modules.homeManager; [
      ai-mcp
      ai-skills
      graphify
      herdr
      opencode
      pi
      rtk
    ];
  };
}
