{
  appSource,
  pkgs,
  repoLink,
  ...
}:

{
  home.file.".local/bin/git-ai-commit".source = repoLink (appSource "git" "scripts/git-ai-commit");

  programs.git = {
    enable = true;
    settings = {
      user = {
        name = "SpreadZhao";
        email = "spreadzhao@outlook.com";
      };
      pull.rebase = true;
      rebase.autoStash = true;
      diff.gpg = {
        textconv = "${pkgs.gnupg}/bin/gpg --quiet --no-tty --decrypt";
        cachetextconv = false;
      };
    };
  };
}
