{
  plugins.blink-cmp = {
    enable = true;
    settings = {
      cmdline.completion.menu.auto_show = true;
      completion = {
        accept.auto_brackets.blocked_filetypes = [ "nix" ];
        ghost_text.enabled = true;
        trigger.show_on_backspace = true;
        menu = {
          direction_priority.__raw = "require('spreadconfig.completion').direction_priority";

          draw = {
            snippet_indicator = "◦";
            treesitter = [ "lsp" ];
            columns = [
              [ "label" ]
              {
                __unkeyed-1 = "kind_icon";
                __unkeyed-2 = "kind";
                gap = 1;
              }
              {
                __unkeyed-1 = "source_name";
                gap = 1;
              }
            ];

            components.kind_icon = {
              text.__raw = "require('spreadconfig.completion').kind_icon";
              highlight.__raw = "require('spreadconfig.completion').kind_highlight";
            };
          };
        };
      };
      fuzzy = {
        implementation = "rust";
        sorts = [
          "exact"
          "score"
          "sort_text"
        ];
        prebuilt_binaries.download = false;
      };
      sources = {
        default.__raw = "require('spreadconfig.completion').sources";
        providers.path.opts.get_cwd.__raw = "function() return vim.fn.getcwd() end";
      };
    };
    lazyLoad = {
      enable = true;
      settings.event = [
        "InsertEnter"
        "CmdlineEnter"
      ];
    };
  };

  extraFiles."lua/spreadconfig/completion.lua".source = ../lua/completion.lua;
}
