{
  description = "CLI agent packages";

  inputs.llm-agents.url = "github:numtide/llm-agents.nix";

  outputs =
    { llm-agents, ... }:
    let
      pkgs = llm-agents.inputs.nixpkgs.legacyPackages.x86_64-linux;
      agents = llm-agents.packages.x86_64-linux;
      agent-notify = pkgs.callPackage ./agent-notify { };
    in
    {
      packages.x86_64-linux.agent-notify = agent-notify;
      packages.x86_64-linux.default = pkgs.linkFarm "agents" {
        inherit (agents) codex;
        inherit agent-notify;
        claude = agents.claude-code;
        agy = agents.antigravity-cli;
        versions = pkgs.writeTextFile {
          name = "agent-versions";
          text = ''
            codex ${agents.codex.version}
            claude ${agents.claude-code.version}
            agy ${agents.antigravity-cli.version}
          '';
          checkPhase = ''
            test -x ${agents.codex}/bin/codex
            test -x ${agents.claude-code}/bin/claude
            test -x ${agents.antigravity-cli}/bin/agy
            test -x ${agent-notify}/bin/agent-notify
            test -r ${agent-notify}/share/systemd/user/agent-notify.service
            test -r ${agents.codex}/share/zsh/site-functions/_codex
            test -r ${agents.codex}/share/bash-completion/completions/codex.bash
            test -r ${agents.codex}/share/fish/vendor_completions.d/codex.fish
          '';
        };
      };
    };
}
