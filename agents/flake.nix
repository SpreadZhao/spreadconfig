{
  description = "CLI agent packages";

  inputs.llm-agents.url = "github:numtide/llm-agents.nix";

  outputs =
    { llm-agents, ... }:
    let
      agents = llm-agents.packages.x86_64-linux;
    in
    {
      packages.x86_64-linux.default = llm-agents.inputs.nixpkgs.legacyPackages.x86_64-linux.buildEnv {
        name = "agents";
        paths = with agents; [
          codex
          claude-code
          antigravity-cli
        ];
        pathsToLink = [
          "/bin"
          "/share"
        ];
        postBuild = ''
          for cmd in codex claude agy; do
            test -x "$out/bin/$cmd"
          done
          test -r "$out/share/zsh/site-functions/_codex"
          test -r "$out/share/bash-completion/completions/codex.bash"
          test -r "$out/share/fish/vendor_completions.d/codex.fish"
          cat > "$out/versions" <<EOF
          codex ${agents.codex.version}
          claude ${agents.claude-code.version}
          agy ${agents.antigravity-cli.version}
          EOF
        '';
      };
    };
}
