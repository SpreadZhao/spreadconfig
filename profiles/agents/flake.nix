{
  description = "CLI agent packages";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    codex = {
      url = "github:sadjow/codex-cli-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    claude-code = {
      url = "github:sadjow/claude-code-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    antigravity = {
      url = "github:Moraxyc/nur-packages";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs:
    let
      system = "x86_64-linux";
      pkgs = inputs.nixpkgs.legacyPackages.${system};
      codex = inputs.codex.packages.${system}.codex;
      claude = inputs.claude-code.packages.${system}.claude-code;
      agy = inputs.antigravity.packages.${system}.antigravity-cli;
    in
    {
      packages.${system}.default = pkgs.linkFarm "agents" {
        inherit codex claude agy;
        versions = pkgs.writeTextFile {
          name = "agent-versions";
          text = ''
            codex ${codex.version}
            claude ${claude.version}
            agy ${agy.version}
          '';
          checkPhase = ''
            test -x ${codex}/bin/codex
            test -x ${claude}/bin/claude
            test -x ${agy}/bin/agy
            test -r ${codex}/share/zsh/site-functions/_codex
            test -r ${codex}/share/bash-completion/completions/codex.bash
            test -r ${codex}/share/fish/vendor_completions.d/codex.fish
          '';
        };
      };
    };
}
