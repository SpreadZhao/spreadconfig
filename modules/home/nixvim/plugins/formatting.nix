{ ... }: {
  plugins = {
    conform-nvim = {
      enable = true;
      settings = {
        notify_on_error = true;
        notify_no_formatters = true;
        formatters_by_ft = {
          bash = [ "shfmt" ];
          zsh = [ "shfmt" ];
          sh = [ "shfmt" ];
          c = [ "clang-format" ];
          cpp = [ "clang-format" ];
          cmake = [ "cmake_format" ];
          html = [ "xmlstarlet" ];
          xml = [ "xmlstarlet" ];
          python = [ "ruff_format" ];
          rust = [ "rustfmt" ];
          lua = [ "stylua" ];
          json = [ "jq" ];
          nix = [ "nixfmt" ];
        };
      };
      lazyLoad = {
        enable = true;
        settings = {
          cmd = "ConformInfo";
          keys = [
            {
              __unkeyed-1 = "<leader>cb";
              __unkeyed-2.__raw = ''
                function()
                    require('conform').format { async = true, lsp_format = 'fallback' }
                end
              '';
              mode = "n";
              desc = "Conform Buffer";
            }
          ];
        };
      };
    };
  };

}
