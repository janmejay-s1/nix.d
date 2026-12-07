{config, lib, pkgs, ai, ... }:
let
  cfg = config.nixvim;
  mkRaw = lib.generators.mkLuaInline;
  vertical = cfg.telescope.layout == "vertical";
  telescope_layout_config = {
    width = 0.95;
  } // (
    if vertical
    then { height = 0.95; preview_height = cfg.telescope.previewSize; }
    else { preview_width = cfg.telescope.previewSize; }
  );
  telescope_picker_config = {
    symbol_width = 94;
    symbol_type_width = 10;
    layout_config = telescope_layout_config;
  };
  telescope_dropdown_config = {
    winblend = 10;
    layout_config = {
      width = 0.95;
      height = 0.4;
    };
  };
  nearestQuote = ''
    function()
      local line, col = vim.api.nvim_get_current_line(), vim.fn.col('.')
      local best, best_score
      for _, q in ipairs({ '"', "'", '`' }) do
        local open
        for i = 1, #line do
          if line:sub(i, i) == q and line:sub(i - 1, i - 1) ~= '\\' then
            if open == nil then
              open = i
            else
              local score = (open <= col and col <= i) and (1000000 + open) or -open
              if best_score == nil or score > best_score then best, best_score = q, score end
              open = nil
            end
          end
        end
      end
      return best
    end
  '';
  withQuotedText = picker: mkRaw ''
    function()
      local q = (${nearestQuote})()
      local pos = vim.fn.getpos('.')
      local reg, regtype = vim.fn.getreg('"'), vim.fn.getregtype('"')
      if q then vim.cmd('normal! yi' .. q) end
      local text = vim.fn.getreg('"')
      vim.fn.setreg('"', reg, regtype)
      vim.fn.setpos('.', pos)
      if q and text ~= "" then
        ${picker}
      end
    end
  '';
  aiCmpSource = (
    if ai == "copilot" then [{ name = "copilot"; priority = 400; }]
    else if ai == "codeium" then [{ name = "codeium"; priority = 400; }]
    else []
  );
in{
  options.nixvim = {
    enable = lib.mkEnableOption "Setup nixvim";
    ai = lib.mkOption {
      type = lib.types.enum [ "copilot" "codeium" ];
      default = "copilot";
      description = "The AI assistant to use in nixvim.";
    };
    telescope = {
      layout = lib.mkOption {
        type = lib.types.enum [ "horizontal" "vertical" ];
        default = "horizontal";
        description = "Telescope layout: preview beside (horizontal) or above (vertical) the result list.";
      };
      previewSize = lib.mkOption {
        type = lib.types.float;
        default = 0.5;
        description = "Fraction of the telescope window given to the preview.";
      };
    };
  };

  config = lib.mkIf cfg.enable {
    home.file.".config/sym_xlate.nvim.lua".source = ../../dots/sym_xlate.nvim.lua;

    programs.nixvim = {
      config = {
        nixpkgs.pkgs = pkgs;
        enable = true;
        globals = {
          mapleader = " ";
          table_mode_map_prefix = "<leader>T";
          table_mode_corner = "+";
        };
        extraPlugins = [ pkgs.vimPlugins.vim-table-mode ];
        opts = {
          title = true;
          titlestring = "nvim: %{fnamemodify(getcwd(), ':~')}";
          relativenumber = true;
          number = true;
          shiftwidth = 2;
          list = true;
          listchars = "tab:»\\ ,trail:·,nbsp:␣";
          clipboard = "unnamedplus";
          expandtab = true;
          tabstop = 2;
          softtabstop = 2;
          cursorline = true;
          signcolumn = "yes";
          foldenable = true;
          foldmethod = "indent";
          foldlevelstart = 99;
          undofile = true;
          exrc = true;
        };
        extraConfigLua = ''
          vim.cmd('source ~/.config/sym_xlate.nvim.lua')

          do
            local undodir = vim.fn.stdpath('run') .. '/nvim-undo-' .. vim.fn.getpid()
            vim.fn.mkdir(undodir, 'p')
            vim.opt.undodir = undodir
            vim.api.nvim_create_autocmd('VimLeavePre', {
              callback = function() vim.fn.delete(undodir, 'rf') end,
            })
          end
        '';
        keymaps = [
          {
            mode = "n";
            key = "yp";
            action = "<cmd>let @+=expand(\"%:.\") . \":\" . line(\".\") | echo \"copied:\" @+<CR>";
          }
          {
            action = "<C-w>";
            key = "<C-j>";
          }
          {
            key = "]q";
            action = "<cmd>cnext<CR>";
          }
          {
            key = "[q";
            action = "<cmd>cprev<CR>";
          }
          {
            key = "gf";
            action = "<cmd>Neotree filesystem reveal focus<CR>";
          }
          {
            key = "<leader>q";
            action = "<cmd>qa<CR>";
          }
          {
            key = "<leader>tt";
            action = "<cmd>Neotree toggle<CR>";
          }
          {
            action = "<cmd>Telescope live_grep<CR>";
            key = "<leader>fg";
          }
          {
            action = "<cmd>Telescope find_files<CR>";
            key = "<leader>ff";
          }
          {
            action = "<cmd>Telescope buffers<CR>";
            key = "<leader> ";
          }
          {
            action = "<cmd>Telescope help_tags<CR>";
            key = "<leader>hh";
          }
          {
            action = "<cmd>Telescope oldfiles<CR>";
            key = "<leader>fr";
          }
          {
            action = "<cmd>Telescope marks<CR>";
            key = "<leader>M";
          }
          {
            action = "<cmd>Telescope registers<CR>";
            key = "<leader>R";
          }
          {
            action = mkRaw "require('telescope.builtin').lsp_definitions";
            key = "gd";
          }
          {
            action = mkRaw "require('telescope.builtin').lsp_references";
            key = "gr";
          }
          {
            action = mkRaw "require('telescope.builtin').lsp_implementations";
            key = "gi";
          }
          {
            action = mkRaw "require('telescope.builtin').lsp_type_definitions";
            key = "gt";
          }
          {
            action = mkRaw "require('fastaction').code_action";
            key = "g/";
          }
          {
            key = "<leader>fw";
            action = mkRaw ''
              function()
                require('telescope.builtin').grep_string({ word_match = "-w" })
              end
            '';
          }
          {
            key = "<leader>fqg";
            action = withQuotedText "require('telescope.builtin').grep_string({ search = text })";
          }
          {
            key = "<leader>fqf";
            action = withQuotedText "require('telescope.builtin').find_files({ default_text = text })";
          }
          {
            mode = [ "o" "x" ];
            key = "iq";
            options.expr = true;
            action = mkRaw "function() local q = (${nearestQuote})() return q and ('i' .. q) or '<Esc>' end";
          }
          {
            action = "<CMD>LspStop<Enter>";
            key = "<leader>lx";
          }
          {
            action = "<CMD>LspStart<Enter>";
            key = "<leader>ls";
          }
          {
            action = "<CMD>LspRestart<Enter>";
            key = "<leader>lr";
          }
          {
            action = mkRaw "require('telescope.builtin').lsp_document_symbols";
            key = "go";
          }
          {
            action = mkRaw "require('telescope.builtin').lsp_dynamic_workspace_symbols";
            key = "gO";
          }
          {
            action = mkRaw "vim.diagnostic.open_float";
            key = "<leader>e";
          }
          {
            action = "<CMD>Lspsaga hover_doc<Enter>";
            key = "K";
          }
          {
            key = "<leader>s";
            action = mkRaw ''
              function()
                require('telescope.builtin').current_buffer_fuzzy_find(
                  require('telescope.themes').get_dropdown(
                    ${lib.generators.toLua {} telescope_dropdown_config}
                  )
                )
              end
            '';
          }
        ];
        dependencies.lean.enable = false; # Lean toolchain comes from elan, not nixpkgs lean4

        colorschemes.catppuccin = {
          enable = true;
          settings = {
            custom_highlights = {
              DiagnosticUnderlineError = {
                fg = "#FF0000";
                sp = "#FF0000";
                undercurl = true;
                underline = false;
                bold = true;
              };
              DiagnosticUnderlineWarn = {
                fg = "#FFA500";
                sp = "#FFA500";
                undercurl = true;
                underline = false;
                bold = true;
              };
              DiagnosticUnderlineInfo = {
                sp = "#89b4fa";
                undercurl = true;
                underline = false;
              };
              DiagnosticUnderlineHint = {
                sp = "#94e2d5";
                undercurl = true;
                underline = false;
              };
              CursorLine = { bg = "#313244"; };
              CursorLineNr = {
                bg = "#cba6f7";
                fg = "#1e1e2e";
                bold = true;
              };
              LineNr = { fg = "#bbbbbb"; };
              CmpBorder = { fg = "#ffffff";};
            };
          };
        };
        plugins = {
          orgmode = {
            enable = true;
            settings = {
              org_agenda_files = "~/projects/agenda.org/**/*";
              org_default_notes_file = "~/Documents/notes.org";
            };
          };
          nvim-surround.enable = true;
          noice = {
            enable = true;
            settings = {
              messages.enabled = false;
              notify.enabled = false;
              lsp = {
                progress.enabled = false;
                hover.enabled = false;
                signature.enabled = false;
                message.enabled = false;
              };
              views.cmdline_popup.position = {
                row = "90%";
                col = "50%";
              };
            };
          };
          fastaction.enable = true;
          indent-blankline.enable = true;
          treesitter = {
            enable = true;
            grammarPackages = pkgs.vimPlugins.nvim-treesitter.allGrammars;
            settings.highlight.enable = true;
          };
          lsp = {
            enable = true;
            servers = {
              lua_ls.enable = true;
              gopls.enable = true;
              rust_analyzer = {
                enable = true;
                # Use rustup's proxy from PATH so each project gets the
                # rust-analyzer matching its rust-toolchain.toml.
                package = null;
                installCargo = false;
                installRustc = false;
              };
              protols.enable = true;
              nixd.enable = true;
              pyright.enable = true;
              clangd.enable = true;
              jsonnet_ls.enable = true;
              bashls.enable = true;
              helm_ls.enable = true;
              ts_ls.enable = true;
              biome.enable = true;
            };
            keymaps = {
              silent = true;
              diagnostic = {
                "<leader>j" = "goto_next";
                "<leader>k" = "goto_prev";
              };
              lspBuf = {
                "K" = "hover";
                "gD" = "declaration";
                "gn" = "rename";
              };
            };
          };
          cmp = {
            enable = true;
            autoEnableSources = true;

            settings = {
              window = {
                completion = {
                  border = "rounded";
                };
                documentation = {
                  border = "rounded";
                };
              };
              sources = [
                {
                  name = "nvim_lsp";
                  priority = 1000;
                }
                {
                  name = "path";
                  priority = 300;
                }
                {
                  name = "nvim_lsp_signature_help";
                  priority = 1000;
                }
                {
                  name = "buffer";
                  priority = 500;
                }
              ] ++ aiCmpSource; # Append AI assistant source here
              mapping = {
                "<C-n>" = "cmp.mapping.select_next_item()";
                "<C-p>" = "cmp.mapping.select_prev_item()";
                "<C-y>" = "cmp.mapping.confirm({ select = true})";
                "<C-e>" = "cmp.mapping.abort()";
              };
            };
          };
          oil.enable = true;
          luasnip.enable = true;
          lualine = {
            enable = true;
            settings = {
              sections = {
                lualine_b = [ "diff" "diagnostics" ];
                lualine_c = [{ __unkeyed-1 = "filename"; path = 1; }];
                lualine_x = [
                  {
                    __unkeyed-1 = mkRaw ''
                        function()
                        return " " .. vim.fn.fnamemodify(vim.fn.getcwd(), ":t")
                        end
                      '';
                  }
                  "encoding"
                  "filetype"
                ];
              };
            };
          };
          neo-tree.enable = true;
          web-devicons.enable = true;
          marks.enable = true;
          nvim-bqf = {
            enable = true;
            settings.preview = {
              win_height = 25;
              win_vheight = 25;
            };
          };
          telescope = {
            enable = true;
            extensions = {
              fzf-native.enable = true;
            };
            settings = {
              defaults = lib.optionalAttrs vertical {
                layout_strategy = "vertical";
                layout_config.vertical = telescope_layout_config;
              } // {
                mappings = {
                  i = {
                    "<C-f>" = mkRaw "require('telescope.actions').to_fuzzy_refine";
                  };
                };
              };
              pickers = {
                lsp_document_symbols = telescope_picker_config;
                lsp_dynamic_workspace_symbols = telescope_picker_config;
                find_files = {
                  follow = true;
                  hidden = true;
                  layout_config = telescope_layout_config;
                };
                live_grep = {
                  follow = true;
                  additional_args = [ "--hidden" ];
                  layout_config = telescope_layout_config;
                };
                registers = {
                  theme = "dropdown";
                  previewer = true;
                  layout_config = {
                    width = 0.8;
                    height = 0.8;
                  };
                };
              };
            };
          };
          fidget = {
            enable = true;
            settings = {
              notification = {
                window = {
                  winblend = 50;
                };
              };
            };
          };
          mini = {
            enable = true;
            modules.icons = { };
            mockDevIcons = true;
          };
          lean = {
            enable = true;
            settings = {
              lsp.enable = true;
              mappings = true;
              abbreviations.enable = true;
              infoview.autoopen = true;
            };
          };
        } // (if ai == "copilot" then {
          copilot-lua = { enable = true; settings.panel.enabled = false; };
          copilot-chat.enable = true;
        } else if ai == "codeium" then {
          windsurf-vim.enable = true;
        } else {}) ;
        autoCmd = [
          {
            event = [ "TextYankPost" ];
            command = "lua vim.highlight.on_yank()";
            pattern = "*";
          }
          {
            event = [ "BufRead" "BufNewFile" ];
            pattern = [ "*/templates/*.yaml" "*/templates/*.tpl" "*/templates/*.txt" ];
            command = "set filetype=helm";
          }
        ];
      };
    };  
  };
}

