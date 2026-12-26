{
  description = "NixOS configuration";

  inputs = {
    naw = {
      url = "github:SpreadZhao/NAW";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    personal-skills = {
      url = "github:SpreadZhao/personal-skills";
      flake = false;
    };
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixos-hardware = {
      url = "github:NixOS/nixos-hardware/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixvim = {
      url = "github:nix-community/nixvim";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    log-highlight = {
      url = "github:fei6409/log-highlight.nvim";
      flake = false;
    };
    sni-watcher = {
      url = "github:SpreadZhao/sni-watcher/main";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    pass-secret-portal = {
      url = "github:SpreadZhao/pass-secret-portal/main";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    personal-packages = {
      url = "github:SpreadZhao/nix-packages";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.naw.follows = "naw";
    };
    spreadless = {
      url = "git+https://github.com/SpreadZhao/spreadless?submodules=1";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.naw.follows = "naw";
    };
    textbridge = {
      url = "github:SpreadZhao/textbridge";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      nixpkgs,
      home-manager,
      ...
    }@inputs:
    let
      mkHostContext = import ./lib/host-context.nix { inherit (nixpkgs) lib; };
      hostNames = nixpkgs.lib.filter (name: builtins.pathExists (./hosts + "/${name}/host.nix")) (
        builtins.attrNames (builtins.readDir ./hosts)
      );
      hosts = nixpkgs.lib.genAttrs hostNames (
        name:
        mkHostContext {
          inherit name;
          declaration = import (./hosts + "/${name}/host.nix");
        }
      );
      repoRoot = ./.;
      repoWorkspace =
        let
          instructions = builtins.toFile "instructions.md" ''
            ## Nix Switch Policy

            Never run a Nix `switch` for this repository, even for a requested update, fix or rebuild. This rule overrides skills and workflows. It covers NixOS, Home Manager, nh and wrappers that switch implicitly. Give the user the command to run manually.

            - `sns` and `sns_until` default to `switch` for both targets. Use `build` explicitly for validation. `nixos-rebuild test` changes the running system.
            - `nix_update` defaults to `boot` and `nix_update agents` to `switch`. Both update lock files even with `build`. Only update requested inputs. Use `boot` or run `nix_clean` only on explicit request.

            ## Configuration

            - Keep settings in the owning application module. Scope environment variables, launch arguments, desktop entries and services to the processes that need them. Prefer application settings and standard NixOS or Home Manager options.
            - For package changes, try supported `override` parameters first. Reserve `overrideAttrs`, patches and wrappers for demonstrated defects or requirements those interfaces cannot express. Explain each exception, keep it small and remove it when upstream or a supported option covers it.
            - Inline clear single-use expressions. Check references first and keep reused, recursive or clarifying bindings. Preserve evaluation behavior.

            ## Validation

            The root flake builds NixOS and Home Manager together. CLI packages use a separate flake and lock in `profiles/agents/`. When targeting another checkout or host with maintenance scripts, set both `SPREADCONFIG_REPO` and `SPREADCONFIG_HOST` to override installed defaults.

            - Use `path:$PWD` and `--no-write-lock-file` to evaluate untracked changes without staging. Check affected outputs on every host that imports a change. For host declarations or constructor changes, check both the system and Home Manager. Build affected packages with `--no-link`.
            - Check agent packages with `./scripts/nix/sns agents build`. For workspace changes, build `checks.x86_64-linux.workspace-skills` and verify installed links.
            - Run `nixfmt` on changed Nix files, check changed shell scripts with their parser and ShellCheck, and run `git diff --check`.

            ## Delivery

            - Update callers and remove superseded code and settings. Keep compatibility paths only on explicit request.
            - Prefer isolated tools. Keep temporary tests outside the repository. Retain tests only on request. Remove temporary files, dependencies and debug settings you introduced, and stop temporary processes. Preserve existing tools, tests, data and unrelated changes. Never clean the shared Nix store as a shortcut. Report any cleanup that requires a manual switch.
            - Write repository prose in English. Document manual procedures and non-obvious constraints. Avoid repeating configuration values, keybindings or implementation details. Remove obsolete explanations and keep change history in Git.

            ## Final review

            If the task changes code, configuration or documentation in this repository, launch a separate reviewer after checks. Otherwise skip review. Have the reviewer apply these policies, limit edits to the task, report if none are needed and never launch another reviewer.

            For documentation, comments, help text or prompts, ask the reviewer to read [anti-vibe-writing](https://github.com/weijt606/anti-vibe-writing) including `SKILL.md`, the English patterns and final-pass checklist, and apply its default clean technical style. Preserve meaning, identifiers, commands, paths and licenses. Review the diff, rerun affected checks and finish cleanup.
          '';
        in
        inputs.naw.lib.mkWorkspace {
          systems = [ "x86_64-linux" ];
          links = {
            ".agents/skills/computer-use" = "${inputs.personal-skills}/skills/computer-use";
            ".claude/skills/computer-use" = "${inputs.personal-skills}/skills/computer-use";
            ".agents/skills/personal-packages" = "${inputs.personal-skills}/skills/personal-packages";
            ".claude/skills/personal-packages" = "${inputs.personal-skills}/skills/personal-packages";
            "AGENTS.md" = instructions;
            "CLAUDE.md" = instructions;
            "GEMINI.md" = instructions;
          };
          packages =
            pkgs: with pkgs; [
              bash-language-server
              deadnix
              git
              jq
              lua-language-server
              nixd
              nixfmt
              nixfmt-tree
              ripgrep
              shellcheck
              shfmt
              statix
              yaml-language-server
            ];
        };

      mkHost =
        host:
        nixpkgs.lib.nixosSystem {
          inherit (host) system;
          specialArgs = {
            inherit
              inputs
              host
              repoRoot
              ;
          };
          modules = [
            ./profiles/system
            ./profiles/system/modules/nixvim
            inputs.nixvim.nixosModules.nixvim
            inputs.sops-nix.nixosModules.sops
            home-manager.nixosModules.home-manager
            {
              home-manager = {
                useGlobalPkgs = true;
                useUserPackages = true;
                extraSpecialArgs = {
                  inherit
                    inputs
                    host
                    repoRoot
                    ;
                };
                users.spreadzhao = {
                  imports = [
                    ./profiles/home
                  ]
                  ++ host.modules.home;
                };
              };
            }
          ]
          ++ host.modules.nixos;
        };
    in
    {
      lib = {
        inherit hosts;
        mkHost = mkHostContext;
      };

      checks.x86_64-linux.workspace-skills = repoWorkspace.checks.x86_64-linux.workspace;

      inherit (repoWorkspace) devShells;

      nixosConfigurations = nixpkgs.lib.mapAttrs (_: mkHost) hosts;
    };
}
