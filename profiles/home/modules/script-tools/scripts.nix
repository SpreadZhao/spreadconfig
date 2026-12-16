{ appEntries, repoLink, ... }:

{
  spreadconfig.scriptFiles = appEntries "script-tools" "scripts" // {
    "config/host_context.sh" = repoLink "scripts/config/host_context.sh";
  };
}
