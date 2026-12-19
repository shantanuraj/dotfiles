-- Built-in SSH sessions use a separate app name but share this configuration.
local is_remote = vim.env.NVIM_APPNAME == "nvim-remote"

local dreja_dir = vim.fn.expand("~/dev/shantanuraj/dreja")
if vim.fn.isdirectory(dreja_dir) == 0 then
  dreja_dir = vim.fn.expand("~/src/shantanuraj/dreja")
end

return require("lazy").setup({
  defaults = {
    lazy = true,
  },
  {
    dir = dreja_dir,
    name = "dreja",
    lazy = false,
    keys = {
      { "<leader>a", "<cmd>Dreja<cr>", desc = "Dreja actions" },
    },
    opts = {
      layout = {
        prompt_position = "right",
        prompt_size = 0.2,
      },
    },
  },
  -- Theme
  {
    "mcchrish/zenbones.nvim",
    lazy = false,
    priority = 1000,
    dependencies = {
      "rktjmp/lush.nvim",
    },
    config = function()
      -- Leave 'background' unset so the TUI can follow terminal color changes.
      vim.cmd.colorscheme(is_remote and "nordbones" or "folio")
    end,
  },

  -- GitHub CoPilot
  {
    "github/copilot.vim",
    lazy = false,
    init = function()
      vim.g.copilot_filetypes = vim.tbl_extend("force", vim.g.copilot_filetypes or {}, {
        gitcommit = true,
      })
    end,
  },

  -- Treesitter
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,
    build = ":TSUpdate",
    config = function()
      require("nvim-treesitter.install").install(require("user.treesitter"), { skip = { installed = true } })
      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("user_treesitter", { clear = true }),
        callback = function(ev)
          if pcall(vim.treesitter.start, ev.buf) then
            vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
          end
        end,
      })
      local ts_repeat_move = require("nvim-treesitter-textobjects.repeatable_move")
      local which_key_status, which_key = pcall(require, "which-key")
      if not which_key_status then
        return
      end
      which_key.add({
        mode = { "n", "o", "x" },
        { ";", ts_repeat_move.repeat_last_move_next, desc = "move next" },
        { ",", ts_repeat_move.repeat_last_move_previous, desc = "move previous" },
        { "f", ts_repeat_move.builtin_f, desc = "move forward" },
        { "F", ts_repeat_move.builtin_F, desc = "move backward" },
        { "t", ts_repeat_move.builtin_t, desc = "move to" },
        { "T", ts_repeat_move.builtin_T, desc = "move to before" },
      })
    end,
    dependencies = {
      {
        "nvim-treesitter/nvim-treesitter-textobjects",
      },
    },
  },

  {
    "nvim-treesitter/nvim-treesitter-textobjects",
    branch = "main",
    init = function()
      -- Disable entire built-in ftplugin mappings to avoid conflicts.
      -- See https://github.com/neovim/neovim/tree/master/runtime/ftplugin for built-in ftplugins.
      vim.g.no_plugin_maps = true
    end,
    config = function()
      local move = require("nvim-treesitter-textobjects.move")
      local moves = {
        ["]m"] = { "goto_next_start", "@function.outer" },
        ["]o"] = {
          "goto_next_start",
          { "@block.inner", "@conditional.inner", "@loop.inner" },
          desc = "Next block, conditional or loop",
        },
        ["]O"] = {
          "goto_next_start",
          { "@block.outer", "@conditional.outer", "@loop.outer" },
          desc = "Next block, conditional or loop (outer)",
        },
        ["]s"] = { "goto_next_start", "@scope", group = "locals", desc = "Next scope" },
        ["]M"] = { "goto_next_end", "@function.outer" },
        ["]["] = { "goto_next_end", "@class.outer" },
        ["[m"] = { "goto_previous_start", "@function.outer" },
        ["[o"] = {
          "goto_previous_start",
          { "@block.inner", "@conditional.inner", "@loop.inner" },
          desc = "Previous block, conditional or loop",
        },
        ["[O"] = {
          "goto_previous_start",
          { "@block.outer", "@conditional.outer", "@loop.outer" },
          desc = "Previous block, conditional or loop (outer)",
        },
        ["[s"] = { "goto_previous_start", "@scope", group = "locals", desc = "Previous scope" },
        ["[M"] = { "goto_previous_end", "@function.outer" },
        ["[]"] = { "goto_previous_end", "@class.outer" },
        ["]a"] = { "goto_next", "@parameter.inner" },
        ["[a"] = { "goto_previous", "@parameter.inner" },
      }
      for lhs, spec in pairs(moves) do
        vim.keymap.set({ "n", "x", "o" }, lhs, function()
          move[spec[1]](spec[2], spec.group)
        end, { desc = spec.desc })
      end
      vim.keymap.set({ "x", "o" }, "as", function()
        require("nvim-treesitter-textobjects.select").select_textobject("@scope", "locals")
      end, { desc = "Select language scope" })
    end,
  },

  -- Lualine
  {
    "nvim-lualine/lualine.nvim",
    event = "VeryLazy",
    dependencies = { "nvim-tree/nvim-web-devicons", opt = true },
    opts = function()
      local function show_macro_recording()
        local recording_register = vim.fn.reg_recording()
        if recording_register == "" then
          return ""
        else
          return "Recording @" .. recording_register
        end
      end

      local oil = {
        sections = {
          lualine_a = {
            "mode",
          },
          lualine_b = {
            {
              "path",
              fmt = function()
                local cwd = vim.fn.getcwd()
                local exp = vim.fn.expand("%:p")
                ---@cast exp string
                local path = exp:sub(7)
                -- drop trailing slash
                path = path:sub(1, #path - 1)

                if path == "" then
                  return "/"
                end

                if path == cwd then
                  return cwd:match("([^/]+)$")
                end

                -- if path is in cwd, remove cwd from path
                if path:sub(1, #cwd) == cwd then
                  path = path:sub(#cwd + 2)
                end
                return path
              end,
            },
          },
        },
        filetypes = { "oil" },
      }

      return {
        sections = {
          lualine_a = {
            "mode",
            { "macro-recording", fmt = show_macro_recording },
          },
          lualine_x = {
            function()
              return require("dreja").statusline()
            end,
          },
          lualine_y = is_remote and { "hostname", "progress" } or { "progress" },
          lualine_z = {
            "location",
            {
              "searchcount",
              maxcount = 999,
              timeout = 500,
            },
          },
        },
        inactive_sections = {
          lualine_x = {
            function()
              return require("dreja").statusline()
            end,
            "location",
          },
        },
        options = {
          theme = is_remote and "nordbones" or require("user.folio").lualine,
          component_separators = "",
          section_separators = "",
          globalstatus = true,
          disabled_filetypes = { statusline = { "dashboard", "alpha" } },
        },
        extensions = {
          "lazy",
          "toggleterm",
          oil,
        },
      }
    end,
    config = function(_, opts)
      local lualine = require("lualine")
      lualine.setup(opts)

      local refresh_statusline = function()
        lualine.refresh({
          place = { "statusline" },
        })
      end

      vim.api.nvim_create_autocmd("RecordingEnter", {
        callback = refresh_statusline,
      })
      vim.api.nvim_create_autocmd("RecordingLeave", {
        callback = refresh_statusline,
      })
    end,
  },

  -- Tmux navigator
  "christoomey/vim-tmux-navigator",

  -- File explorer
  {
    "stevearc/oil.nvim",
    opts = {
      default_file_explorer = true,
      skip_confirm_for_simple_edits = true,
      prompt_save_on_select_new_entry = false,
      use_default_keymaps = false,
      keymaps = {
        ["?"] = "actions.show_help",
        ["<CR>"] = "actions.select",
        ["<C-s>"] = "actions.select_vsplit",
        ["<C-h>"] = "actions.select_split",
        ["<C-t>"] = "actions.select_tab",
        ["<Tab>"] = "actions.preview",
        ["<C-c>"] = "actions.close",
        ["<C-l>"] = "actions.refresh",
        ["-"] = "actions.parent",
        ["_"] = "actions.open_cwd",
        ["`"] = "actions.cd",
        ["~"] = "actions.tcd",
        ["g."] = "actions.toggle_hidden",
        ["gx"] = function()
          local oil = require("oil")
          local cwd = oil.get_current_dir()
          local entry = oil.get_cursor_entry()
          if cwd and entry then
            vim.fn.jobstart({ "open", string.format("%s/%s", cwd, entry.name) })
          end
        end,
        ["gD"] = function()
          local oil = require("oil")
          local cwd = oil.get_current_dir()
          local entry = oil.get_cursor_entry()
          if cwd and entry then
            vim.fn.jobstart({ "open", "-R", string.format("%s/%s", cwd, entry.name) })
          end
        end,
      },
      view_options = {
        is_hidden_file = function(name, _)
          return vim.startswith(name, ".")
        end,
      },
    },
    config = function(_, opts)
      require("oil").setup(opts)
      local which_key_status, which_key = pcall(require, "which-key")
      if not which_key_status then
        return
      end

      which_key.add({
        { "-", "<cmd>Oil<cr>", desc = "Open parent directory" },
      })
    end,
    -- Optional dependencies
    dependencies = { "nvim-tree/nvim-web-devicons" },
  },

  {
    "nvim-mini/mini.files",
    version = false,
    config = {
      mappings = {
        go_in_plus = "<CR>",
        go_out_plus = "-",
      },
    },
    keys = {
      {
        "<leader>e",
        function()
          local MiniFiles = require("mini.files")
          MiniFiles.open(vim.api.nvim_buf_get_name(0))
        end,
        desc = "Toggle file viewer",
      },
    },
  },

  -- Maximizes and restores current window
  { "szw/vim-maximizer", event = "VeryLazy" },

  -- Add, delete, change surroundings
  { "tpope/vim-surround", event = { "BufReadPost", "BufNewFile" } },

  -- Commenting with gc
  {
    "numToStr/Comment.nvim",
    event = "BufRead",
    dependencies = {
      -- context aware commentstring for TypeScript
      "JoosepAlviste/nvim-ts-context-commentstring",
    },
    config = function()
      local opts = {
        pre_hook = function(ctx)
          -- Only for TypeScript React
          if vim.bo.filetype == "typescriptreact" then
            local U = require("Comment.utils")

            -- Determine whether to use linewise or blockwise commentstring
            local type = ctx.ctype == U.ctype.linewise and "__default" or "__multiline"

            -- Determine the location where to calculate commentstring from
            local location = nil
            if ctx.ctype == U.ctype.blockwise then
              location = require("ts_context_commentstring.utils").get_cursor_location()
            elseif ctx.cmotion == U.cmotion.v or ctx.cmotion == U.cmotion.V then
              location = require("ts_context_commentstring.utils").get_visual_start_location()
            end

            return require("ts_context_commentstring.internal").calculate_commentstring({
              key = type,
              location = location,
            })
          end
        end,
      }
      require("Comment").setup(opts)
    end,
  },

  -- Autocompletion
  {
    "hrsh7th/nvim-cmp", -- completion plugin
    event = "InsertEnter",
    dependencies = {
      "hrsh7th/cmp-buffer", -- source for text in buffer
      "hrsh7th/cmp-path", -- source for file system paths
      "saadparwaiz1/cmp_luasnip", -- for autocompletion
      "onsails/lspkind.nvim", -- vs-code like icons for autocompletion
      {
        "L3MON4D3/LuaSnip", -- snippet engine
        dependencies = {
          {
            "rafamadriz/friendly-snippets",
            config = function()
              -- load vs-code like snippets from plugins (e.g. friendly-snippets)
              require("luasnip.loaders.from_vscode").lazy_load()
            end,
          }, -- useful snippets
        },
      },
    },
    opts = function()
      local completion = require("user.completion")
      return completion
    end,
  },

  -- Better text-objects
  {
    "nvim-mini/mini.ai",
    event = "VeryLazy",
    dependencies = { "nvim-treesitter-textobjects" },
    opts = function()
      local ai_indent = function(ai_type)
        local spaces = (" "):rep(vim.o.tabstop)
        local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
        local indents = {} ---@type {line: number, indent: number, text: string}[]

        for l, line in ipairs(lines) do
          if not line:find("^%s*$") then
            indents[#indents + 1] = { line = l, indent = #line:gsub("\t", spaces):match("^%s*"), text = line }
          end
        end

        local ret = {} ---@type (Mini.ai.region | {indent: number})[]

        for i = 1, #indents do
          if i == 1 or indents[i - 1].indent < indents[i].indent then
            local from, to = i, i
            for j = i + 1, #indents do
              if indents[j].indent < indents[i].indent then
                break
              end
              to = j
            end
            from = ai_type == "a" and from > 1 and from - 1 or from
            to = ai_type == "a" and to < #indents and to + 1 or to
            ret[#ret + 1] = {
              indent = indents[i].indent,
              from = { line = indents[from].line, col = ai_type == "a" and 1 or indents[from].indent + 1 },
              to = { line = indents[to].line, col = #indents[to].text },
            }
          end
        end

        return ret
      end

      local ai = require("mini.ai")
      return {
        n_lines = 500,
        custom_textobjects = {
          o = ai.gen_spec.treesitter({
            a = { "@block.outer", "@conditional.outer", "@loop.outer" },
            i = { "@block.inner", "@conditional.inner", "@loop.inner" },
          }, {}),
          f = ai.gen_spec.treesitter({ a = "@function.outer", i = "@function.inner" }, {}),
          c = ai.gen_spec.treesitter({ a = "@class.outer", i = "@class.inner" }, {}),
          u = ai.gen_spec.function_call(), -- u for "Usage"
          U = ai.gen_spec.function_call({ name_pattern = "[%w_]" }), -- without dot in function name
          i = ai_indent,
        },
      }
    end,
    config = function(_, opts)
      require("mini.ai").setup(opts)
      -- register all text objects with which-key

      local which_key_status, which_key = pcall(require, "which-key")
      if not which_key_status then
        return
      end

      ---@type table<string, string|table>
      local i = {
        { "i ", desc = "Whitespace" },
        { 'i"', desc = 'Balanced "' },
        { "i'", desc = "Balanced '" },
        { "i`", desc = "Balanced `" },
        { "i(", desc = "Balanced (" },
        { "i)", desc = "Balanced ) including white-space" },
        { "i>", desc = "Balanced > including white-space" },
        { "i<lt>", desc = "Balanced <" },
        { "i]", desc = "Balanced ] including white-space" },
        { "i[", desc = "Balanced [" },
        { "i}", desc = "Balanced } including white-space" },
        { "i{", desc = "Balanced {" },
        { "i?", desc = "User Prompt" },
        { "i_", desc = "Underscore" },
        { "ia", desc = "Argument" },
        { "ib", desc = "Balanced ), ], }" },
        { "ic", desc = "Class" },
        { "if", desc = "Function" },
        { "io", desc = "Block, conditional, loop" },
        { "iq", desc = "Quote `, \", '" },
        { "it", desc = "Tag" },
      }
      local a = {
        { "a ", desc = "Whitespace" },
        { 'a"', desc = 'Balanced "' },
        { "a'", desc = "Balanced '" },
        { "a`", desc = "Balanced `" },
        { "a(", desc = "Balanced (" },
        { "a)", desc = "Balanced )" },
        { "a>", desc = "Balanced >" },
        { "a<lt>", desc = "Balanced <" },
        { "a]", desc = "Balanced ]" },
        { "a[", desc = "Balanced [" },
        { "a}", desc = "Balanced }" },
        { "a{", desc = "Balanced {" },
        { "a?", desc = "User Prompt" },
        { "a_", desc = "Underscore" },
        { "aa", desc = "Argument" },
        { "ab", desc = "Balanced ), ], }" },
        { "ac", desc = "Class" },
        { "af", desc = "Function" },
        { "ao", desc = "Block, conditional, loop" },
        { "aq", desc = "Quote `, \", '" },
        { "at", desc = "Tag" },
      }

      local function insertPrefixAfterFirstChar(originalTable, prefix)
        local newTable = {}
        for _, entry in ipairs(originalTable) do
          local oldKey = entry[1]
          local newKey = oldKey:sub(1, 1) .. prefix .. oldKey:sub(2)
          table.insert(newTable, { newKey, desc = entry.desc })
        end
        return newTable
      end

      local ic = insertPrefixAfterFirstChar(i, "n")
      local ac = insertPrefixAfterFirstChar(a, "n")

      which_key.add({
        mode = { "o", "x" },
        i,
        a,
        ic,
        ac,
      })
    end,
  },

  -- auto pairs
  {
    "nvim-mini/mini.pairs",
    event = "VeryLazy",
    opts = {},
  },

  -- Managing & installing lsp servers, linters & formatters
  {
    "mason-org/mason.nvim", -- in charge of managing lsp servers, linters & formatters
    event = "VeryLazy",
    opts = {},
  },

  -- Configuring lsp servers
  {
    "neovim/nvim-lspconfig", -- easily configure language servers
    event = { "BufReadPre", "BufNewFile" },
    dependencies = {
      "mason-org/mason-lspconfig.nvim", -- bridges gap b/w mason & lspconfig
      "hrsh7th/cmp-nvim-lsp", -- for autocompletion
    },
    config = require("user.lsp.lspconfig"),
  },
  {
    "j-hui/fidget.nvim",
    event = "LspAttach",
    opts = {
      progress = {
        ignore = {
          "null-ls",
        },
      },
    },
  },

  -- Formatter
  {
    "stevearc/conform.nvim",
    event = { "BufReadPre", "BufNewFile" },
    opts = {
      formatters = {
        biome = {
          condition = function(_, ctx)
            return vim.fs.find({ "biome.json", "biome.jsonc" }, {
              upward = true,
              path = ctx.dirname,
            })[1] ~= nil
          end,
        },
      },
      formatters_by_ft = {
        lua = { "stylua" },
        go = { "goimports", "golines" },
        javascript = { "biome", "prettierd", stop_after_first = true },
        javascriptreact = { "biome", "prettierd", stop_after_first = true },
        typescript = { "biome", "prettierd", stop_after_first = true },
        typescriptreact = { "biome", "prettierd", stop_after_first = true },
        json = { "biome", "prettierd", stop_after_first = true },
        jsonc = { "biome", "prettierd", stop_after_first = true },
        yaml = { "prettierd" },
        markdown = { "prettierd" },
        mdx = { "prettierd" },
        html = { "prettierd" },
        css = { "prettierd" },
        scss = { "prettierd" },
        astro = { "prettierd" },
        svelte = { "prettierd" },
      },
      format_on_save = { timeout_ms = 1500, lsp_format = "fallback" },
      default_format_opts = { lsp_format = "fallback" },
    },
  },

  -- Code actions bridge (Go struct tag edits)
  {
    "nvimtools/none-ls.nvim",
    ft = "go",
    dependencies = { "mason.nvim" },
    config = function()
      require("user.lsp.null-ls")
    end,
  },

  -- Mason tool auto-installer (formatters + linters)
  {
    "WhoIsSethDaniel/mason-tool-installer.nvim",
    dependencies = { "mason.nvim" },
    event = "VeryLazy",
    opts = {
      ensure_installed = {
        "stylua",
        "prettierd",
        "goimports",
        "golines",
        "gomodifytags",
      },
    },
  },

  -- Git custom commands
  {
    dir = "./git",
    virtual = true,
    event = { "BufReadPost" },
    config = function()
      require("user.git.config").setup()
    end,
    keys = {
      { "gr", vim.cmd.GitOpenFileOnRemote, desc = "Open selection on remote" },
      { "gR", vim.cmd.GitOpenLineOnRemote, desc = "Open commit on remote" },
    },
  },

  -- Git blame, gutter
  {
    "lewis6991/gitsigns.nvim",
    event = { "BufReadPre", "BufNewFile" },
    opts = {
      signs = {
        add = { text = "▎" },
        change = { text = "▎" },
        delete = { text = "" },
        topdelete = { text = "" },
        changedelete = { text = "▎" },
        untracked = { text = "▎" },
      },
      current_line_blame = true,
      on_attach = function(buffer)
        local gs = package.loaded.gitsigns

        local function map(mode, l, r, desc)
          vim.keymap.set(mode, l, r, { buffer = buffer, desc = desc })
        end

      -- stylua: ignore start
      map("n", "]g", gs.next_hunk, "Next Hunk")
      map("n", "[g", gs.prev_hunk, "Prev Hunk")
      map({ "n", "v" }, "<leader>ggs", ":Gitsigns stage_hunk<CR>", "Stage Hunk")
      map({ "n", "v" }, "<leader>ggr", ":Gitsigns reset_hunk<CR>", "Reset Hunk")
      map("n", "<leader>ggu", gs.undo_stage_hunk, "Undo Stage Hunk")
      map("n", "<leader>ggp", gs.preview_hunk, "Preview Hunk")
      map("n", "<leader>ggb", function() gs.blame_line({ full = true }) end, "Blame Line")
      map("n", "<leader>ggd", gs.diffthis, "Diff This")
      map("n", "<leader>ggD", function() gs.diffthis("~") end, "Diff This ~")
      map({ "o", "x" }, "ig", ":<C-U>Gitsigns select_hunk<CR>", "GitSigns Select Hunk")
      end,
    },
  },

  -- Highlight TODOs
  {
    "folke/todo-comments.nvim",
    event = "BufReadPost",
    dependencies = "nvim-lua/plenary.nvim",
    config = function()
      require("todo-comments").setup({})
    end,
  },

  {
    "RRethy/vim-illuminate",
    event = { "LspAttach" },
    opts = { delay = 200, modes_denylist = { "i" } },
    config = function(_, opts)
      require("illuminate").configure(opts)

      local function map(key, dir, buffer)
        vim.keymap.set("n", key, function()
          require("illuminate")["goto_" .. dir .. "_reference"](false)
        end, { desc = dir:sub(1, 1):upper() .. dir:sub(2) .. " Reference", buffer = buffer })
      end

      map("]]", "next")
      map("[[", "prev")

      -- also set it after loading ftplugins, since a lot overwrite [[ and ]]
      vim.api.nvim_create_autocmd("FileType", {
        callback = function()
          local buffer = vim.api.nvim_get_current_buf()
          map("]]", "next", buffer)
          map("[[", "prev", buffer)
        end,
      })
    end,
    keys = {
      { "]]", desc = "Next Reference" },
      { "[[", desc = "Prev Reference" },
    },
  },

  {
    "folke/snacks.nvim",
    priority = 1000,
    lazy = false,
    ---@type snacks.Config
    opts = {
      bigfile = { enabled = true },
      dashboard = {
        preset = {
          header = ([[
██╗   ██╗██╗███╗   ███╗          Z~
██║   ██║██║████╗ ████║      Z    ~
██║   ██║██║██╔████╔██║   z       ~
╚██╗ ██╔╝██║██║╚██╔╝██║ z         ~
 ╚████╔╝ ██║██║ ╚═╝ ██║           ~
  ╚═══╝  ╚═╝╚═╝     ╚═╝           ~]]):gsub("~", " "),
        },
        keys = {
          { icon = " ", key = "f", desc = "Find file", action = ":lua Snacks.dashboard.pick('files')" },
          { icon = " ", key = "n", desc = "New file", action = ":ene | startinsert" },
          { icon = " ", key = "r", desc = "Recent files", action = ":lua Snacks.dashboard.pick('oldfiles')" },
          { icon = " ", key = "g", desc = "Find text", action = ":lua Snacks.dashboard.pick('live_grep')" },
          {
            icon = " ",
            key = "c",
            desc = "Config",
            action = ":lua Snacks.dashboard.pick('files', {cwd = vim.fn.stdpath('config')})",
          },
          { icon = "󰒲 ", key = "L", desc = "Lazy", action = ":Lazy", enabled = package.loaded.lazy ~= nil },
          { icon = " ", key = "q", desc = "Quit", action = ":qa" },
        },
        sections = {
          { section = "header" },
          { section = "keys", gap = 1, padding = 1 },

          {
            pane = 2,
            icon = " ",
            desc = "Browse Repo",
            padding = 1,
            key = "b",
            enabled = function()
              return Snacks.git.get_root() ~= nil
            end,
            action = function()
              Snacks.gitbrowse()
            end,
          },
          {
            pane = 2,
            icon = " ",
            title = "Recent Files",
            section = "recent_files",
            cwd = true,
            indent = 2,
            padding = 1,
          },
          { pane = 2, icon = " ", title = "Projects", section = "projects", indent = 2, padding = 1 },
          {
            pane = 2,
            icon = " ",
            title = "Git Status",
            section = "terminal",
            enabled = function()
              return Snacks.git.get_root() ~= nil
            end,
            cmd = "git status --short --branch --renames",
            height = 5,
            padding = 1,
            ttl = 5 * 60,
            indent = 3,
          },
        },
      },
      indent = { enabled = false },
      input = { enabled = true },
      picker = {
        layouts = {
          default = {
            preset = "ivy",
            layout = {
              position = "bottom",
              height = 0.45,
              backdrop = false,
            },
          },
        },
      },
      notifier = { enabled = true },
      quickfile = { enabled = true },
      scope = { enabled = true },
      scroll = { enabled = false },
      statuscolumn = { enabled = false },
      words = { enabled = false },
      zen = { enabled = true },
    },
    keys = {
      {
        "<leader>.",
        function()
          Snacks.scratch()
        end,
        desc = "Toggle Scratch Buffer",
      },

      -- Pickers
      {
        "<leader>'",
        function()
          local picker = Snacks.picker.resume()
          if picker then
            -- Snacks defers show() via the matcher loop; set focus on opts so
            -- the deferred self:focus() lands on the list instead of the input.
            picker.opts.focus = "list"
          end
        end,
        desc = "Resume picker",
      },
      {
        "<leader><space>",
        function()
          vim.fn.system("git rev-parse --is-inside-work-tree")
          if vim.v.shell_error == 0 then
            Snacks.picker.git_files()
          else
            Snacks.picker.files({ hidden = true, follow = true, exclude = { ".git/*" } })
          end
        end,
        desc = "Go to File",
      },
      {
        "<C-f>",
        function()
          Snacks.picker.grep({ hidden = true, exclude = { "**/.git/*" } })
        end,
        desc = "Find in project",
      },
      {
        "<leader>fx",
        function()
          Snacks.picker.grep({
            hidden = true,
            exclude = {
              "**/.git/*",
              "**/test/**",
              "**/tests/**",
              "**/__tests__/**",
              "**/testdata/**",
              "*_test.*",
              "*.test.*",
              "*.spec.*",
              "**/docs/**",
              "*.md",
            },
          })
        end,
        desc = "Find in project (no tests/docs)",
      },
      {
        "<leader>ft",
        function()
          Snacks.picker.lsp_workspace_symbols()
        end,
        desc = "Go to Symbol in workspace",
      },
      {
        "<leader>ff",
        function()
          Snacks.picker.grep()
        end,
        desc = "Live grep",
      },
      {
        "<leader>fg",
        function()
          Snacks.picker.grep({ exclude = { "*.json", "*.po", ".git" } })
        end,
        desc = "Find excluding translations",
      },
      {
        "<leader>fw",
        function()
          Snacks.picker.grep_word({ args = { "-F", "--hidden" }, exclude = { "**/.git/*" } })
        end,
        desc = "Find word",
      },
      {
        "<leader>fp",
        function()
          Snacks.picker.grep({ cwd = vim.fn.expand("%:p:h") })
        end,
        desc = "Find in directory",
      },

      {
        "<leader>fb",
        function()
          Snacks.picker.buffers()
        end,
        desc = "Go to Buffer",
      },
      {
        "<leader>fh",
        function()
          Snacks.picker.help()
        end,
        desc = "Find Help",
      },
      {
        "<leader>fd",
        function()
          Snacks.picker.diagnostics({ focus = "list" })
        end,
        desc = "Go to diagnostic",
      },
      {
        "<leader>fm",
        function()
          Snacks.picker.marks()
        end,
        desc = "Go to Mark",
      },
      {
        "<leader>fr",
        function()
          Snacks.picker.recent({ filter = { cwd = true } })
        end,
        desc = "Find recent files",
      },
      {
        "<leader>fR",
        function()
          Snacks.picker.registers()
        end,
        desc = "Show registers",
      },
      {
        "<M-f>",
        function()
          Snacks.picker.lines()
        end,
        desc = "Find in current file",
      },
      {
        "<leader>u",
        function()
          Snacks.picker.undo({ focus = "list" })
        end,
        desc = "Show undo history",
      },

      -- Git
      {
        "<leader>gm",
        function()
          Snacks.picker.git_status()
        end,
        desc = "Go to modified files",
      },
      {
        "<leader>gl",
        function()
          Snacks.picker.git_log()
        end,
        desc = "Checkout commmit",
      },
      {
        "<leader>gc",
        function()
          Snacks.picker.git_log_file()
        end,
        desc = "Checkout commit [file]",
      },
      {
        "<leader>gb",
        function()
          Snacks.picker.git_branches()
        end,
        desc = "Checkout branch",
      },
      {
        "<leader>gs",
        function()
          Snacks.picker.git_stash()
        end,
        desc = "Pop Stash",
      },

      -- LSP
      {
        "gf",
        function()
          Snacks.picker.lsp_references()
        end,
        desc = "LSP references",
      },
    },
  },

  -- Which key
  {
    "folke/which-key.nvim",
    opts = {
      preset = "helix",
    },
  },

  -- Leap
  {
    "https://codeberg.org/andyg/leap.nvim",
    lazy = false,
    config = function()
      vim.keymap.set({ "n", "x", "o" }, "s", "<Plug>(leap)", { desc = "Leap" })
      vim.keymap.set("n", "S", "<Plug>(leap-from-window)", { desc = "Leap from window" })
    end,
  },

  -- Floating terminal
  {
    "akinsho/toggleterm.nvim",
    tag = "v2.6.0",
    event = "VeryLazy",
    opts = {
      open_mapping = [[<c-\>]],
      hide_numbers = true,
      shade_filetypes = {},
      shade_terminals = false,
      start_in_insert = true,
      persist_size = true,
      direction = "float",
      close_on_exit = true,
      shell = vim.o.shell .. " -l",
    },
  },
})
