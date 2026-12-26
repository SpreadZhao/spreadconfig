{ repoLink, ... }:

{
  home.file = {
    ".local/bin/nix_clean".source = repoLink "scripts/nix/nix_clean";
    ".local/bin/nix_update".source = repoLink "scripts/nix/nix_update";
    ".local/bin/sns".source = repoLink "scripts/nix/sns";
    ".local/bin/sns_until".source = repoLink "scripts/nix/sns_until";
  };
}
