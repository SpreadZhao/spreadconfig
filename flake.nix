{
  description = "NixOS configuration";

  inputs = {
    llm-agents.url = "github:numtide/llm-agents.nix";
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
    nixos-hardware.url = "github:NixOS/nixos-hardware/master";
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixvim = {
      url = "github:nix-community/nixvim";
    };
    log-highlight = {
      url = "github:fei6409/log-highlight.nvim";
      flake = false;
    };
    nixos-best-practices-skill = {
      url = "github:lihaoze123/my-claude-code/main";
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
          targets = [
            "codex"
            "claude"
            "agy"
          ];
        in
        inputs.naw.lib.mkWorkspace {
          systems = [ "x86_64-linux" ];
          skills = {
            spreadconfig-nix = {
              src = "${inputs.personal-skills}/skills/spreadconfig-nix";
              inherit targets;
            };
            nixos-best-practices = {
              src = "${inputs.nixos-best-practices-skill}/skills/nixos-best-practices";
              inherit targets;
            };
          };
          # Keep repository policy in the source configuration, not generated instruction files.
          instructions = [
            {
              inherit targets;
              text = ''
                ## Nix Switch Policy

                - For any Nix-related work in this repository, never execute `switch`; the user performs that step manually.
                - This includes `nixos-rebuild switch`, `home-manager switch`, `nh os switch`, `nh home switch`, and any wrapper or update script that invokes `switch`, including through its default arguments.
                - Evaluation, builds, formatting, and other checks that do not activate the configuration are allowed. When a switch is needed, provide the command for the user to run instead of executing it.
                - Requests to change, update, fix, or rebuild Nix configuration do not authorize an automatic switch. This repository-wide rule takes precedence over any skill or workflow that recommends running `switch`.

                ## Application Configuration and Packaging

                - Prefer standard NixOS/Home Manager options and application settings for environment variables, launch arguments, desktop entries, and services. Keep the upstream package unmodified when module options such as `xdg.desktopEntries` or `programs.<name>.commandLineArgs` can express the change. Keep configuration in the owning application module and scope it to the processes that need it.
                - When the package itself must change, use its existing parameters through `override` for supported build features, dependency selection, and build flags before changing derivation attributes. Preserve the upstream package definition when its interfaces can express the requirement.
                - Use `overrideAttrs`, patches, or wrappers (`symlinkJoin`, `makeWrapper`, `wrapProgram`) only for demonstrated packaging/runtime defects or requirements that module options and `override` parameters cannot express. Keep each exception small, explain the concrete need, and remove it when a supported configuration or upstream fix covers that need.

                ## Local Variables

                - Inline values used only once when the expression is clear at the use site. Do not introduce a local variable just to name a literal, list, attribute set, or simple expression.
                - Keep bindings that are reused, recursive, or make a complex expression easier to read. Check actual references before inlining; do not duplicate shared values or change evaluation behavior.

                ## Clean Delivery Policy

                - Deliver only the files, dependencies, configuration, and behavior needed for the requested result. Before finishing, actively review the working tree and clean up this task's temporary tests, fixtures, validation reports, logs, caches, intermediate outputs, and debug code or settings. Do not leave cleanup for the user.
                - Testing during development is encouraged, but temporary unit tests and other verification scripts belong outside the repository and must be removed after use. Keep tests in the delivered project only when the user explicitly asks to retain them. Remove test-only helpers, command-line options, and documentation references as well.
                - Prefer temporary, isolated environments such as `nix shell` or `nix develop` for tools needed only for testing. Remove packages and dependencies added solely for development, testing, or debugging from persistent configuration and profiles when they are not needed by the delivered result.
                - Stop temporary processes and services, undo temporary environment or configuration changes, and remove temporary files created for this task, including those outside the repository. Preserve anything that is part of the requested result.
                - Limit cleanup to changes and resources introduced by this task. Preserve the user's existing tools, data, tests, and unrelated modifications. Do not delete shared Nix Store contents or run broad garbage collection as a cleanup shortcut.
                - Cleanup must respect the Nix Switch Policy. If removing a live dependency or other temporary state requires a prohibited action, prepare the configuration change, report exactly what remains, and provide the manual command; do not execute `switch` or claim cleanup is complete.

                ## Current-State Implementation

                - When a requested change replaces or retires behavior, implement the intended final state directly. Update affected callers and remove superseded code, configuration, dependencies, and comments within the task's scope.
                - Do not keep compatibility aliases, wrappers, duplicate paths, fallback branches, or legacy settings for behavior the user has retired unless the user explicitly requests that compatibility. Hypothetical old clients or installations are not a reason to preserve it.
                - During implementation and code review, trace the affected callers and configuration. Check that the replacement is complete and remove obsolete compatibility logic instead of leaving it for later cleanup.

                ## Current-State Documentation

                - Write documentation, comments, help text, and repository guidance for a new reader using the current implementation. Readers should not need Git history to understand setup, behavior, or maintenance.
                - After a change, rewrite or remove affected prose so it describes the final implementation. Do not append a change summary or a narrative of each task to the documentation.
                - Remove descriptions of deleted settings, abandoned workarounds, superseded designs, and completed migrations. Do not document their absence or removal merely to record what changed. Keep history in Git or an explicitly requested changelog; retain background only when it explains a current requirement or an active migration.
                - During review, check affected prose against the current code and configuration. Remove stale historical context and duplicate explanations. Keep only what helps a new reader use or maintain the repository as it stands.

                ## Final Review

                - Launch a separate review agent only when the task modifies code, configuration, or documentation in the current repository. Skip this step for tasks that leave repository files unchanged, such as research, investigation, answering questions, or committing existing work.
                - Before launching the reviewer, finish the main work and its checks. Self-review alone does not satisfy this step when repository files change.
                - Have the reviewer check all modified code, configuration, and documentation against the repository policies above:
                  - Application Configuration and Packaging: use native Nix expressions and standard NixOS/Home Manager module options instead of unnecessary package overrides (`override`, `overrideAttrs`, patches, or wrappers).
                  - Local Variables: inline single-use values when clear at the use site and keep only bindings that are reused, recursive, or clarify complex expressions.
                  - Current-State Implementation and Clean Delivery: implement the final state directly, update affected callers, and remove superseded code, compatibility branches, and temporary test or debug artifacts.
                  - Current-State Documentation: keep repository prose in English and describe only the current implementation, without intermediate states, migration narratives, or change summaries.
                - When the task modifies documentation, comments, help text, or prompts, ask the reviewer to read [anti-vibe-writing](https://github.com/weijt606/anti-vibe-writing), including its `SKILL.md`, English patterns reference, and final-pass checklist, and apply its default clean technical style. Edit unclear or repetitive text, remove outdated claims and obsolete commented-out code, and merge duplicate explanations while preserving technical meaning, behavior, identifiers, paths, commands, and license notices.
                - Limit review edits to the task's scope and directly affected files; report when no changes are needed.
                - The reviewer must not launch another review agent. The primary agent reviews the reviewer's diff, reruns checks affected by the edits, and completes cleanup before the final response. Both agents follow the Nix Switch Policy and Clean Delivery Policy.
              '';
            }
          ];
          packages =
            pkgs: with pkgs; [
              deadnix
              git
              jq
              nixfmt
              nixfmt-tree
              ripgrep
              shellcheck
              shfmt
              statix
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
            ./modules/nixos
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
                    inputs.nixvim.homeModules.nixvim
                    ./modules/home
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

      devShells = repoWorkspace.devShells;

      nixosConfigurations = nixpkgs.lib.mapAttrs (_: mkHost) hosts;
    };
}
