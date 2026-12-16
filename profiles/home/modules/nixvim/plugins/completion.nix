{ ... }: {
  plugins = {
    blink-cmp = {
      enable = true;
      settings = {
        keymap = {
          preset = "default";
        };
        cmdline = {
          completion = {
            list.selection = {
              preselect = true;
            };
            menu.auto_show = true;
          };
        };
        appearance = {
          nerd_font_variant = "mono";
        };
        completion = {
          accept.auto_brackets.blocked_filetypes = [ "nix" ];
          ghost_text = {
            enabled = true;
          };
          trigger = {
            prefetch_on_insert = false;
            show_on_backspace = true;
          };
          menu = {
            direction_priority.__raw = "require('spreadconfig.completion').direction_priority";

            draw = {
              snippet_indicator = "◦";
              treesitter = [ "lsp" ];
              columns.__raw = "require('spreadconfig.completion').columns";

              components = {
                kind_icon = {
                  ellipsis = false;
                  text.__raw = "require('spreadconfig.completion').kind_icon";
                  highlight.__raw = "require('spreadconfig.completion').kind_highlight";
                };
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
          prebuilt_binaries = {
            download = false;
          };
        };
        sources = {
          default.__raw = "require('spreadconfig.completion').sources";
          providers = {
            path = {
              opts = {
                get_cwd.__raw = "function() return vim.fn.getcwd() end";
              };
            };
          };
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
  };

  extraFiles."lua/spreadconfig/completion.lua".source = ../lua/completion.lua;
}
