{ pkgs, ... }:

{
  services.greetd = {
    enable = true;
    settings = {
      default_session.command = "${pkgs.greetd}/bin/agreety --cmd zsh";
      initial_session = {
        command = "dwl-session";
        user = "spreadzhao";
      };
    };
  };
}
