{
  lib,
  inputs,
  ...
}:

{
  nix =
    let
      flakeInputs = lib.filterAttrs (name: input: name != "self" && lib.isType "flake" input) inputs;
    in
    {
      settings = {
        # Enable flakes and the nix CLI.
        experimental-features = [
          "nix-command"
          "flakes"
        ];
        # Disable the global registry.
        flake-registry = "";
        # Keep the search path aligned with the flake registry.
        nix-path = lib.mapAttrsToList (n: _: "${n}=flake:${n}") flakeInputs;
        substituters = lib.mkForce [
          "https://mirrors.ustc.edu.cn/nix-channels/store?priority=10"
          "https://mirrors.tuna.tsinghua.edu.cn/nix-channels/store?priority=20"
          "https://cache.nixos.org?priority=40"
        ];
        filetransfer-retry-attempts = 3;
        connect-timeout = 10;
        stalled-download-timeout = 90;
        http-connections = 10;
        max-jobs = 2;
        cores = 4;
      };
      # Disable channels.
      channel.enable = false;

      # Match the registry to the locked flake inputs.
      registry = lib.mapAttrs (_: flake: { inherit flake; }) flakeInputs;

      daemonIOSchedClass = lib.mkDefault "idle";
      daemonCPUSchedPolicy = lib.mkDefault "idle";
    };

  systemd.services.nix-daemon.serviceConfig.Slice = "-.slice";
}
