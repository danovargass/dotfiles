-- Lean, portable Neovim 0.12+ configuration (no LazyVim, no lazy.nvim).
-- Uses built-in vim.pack for plugins and native vim.lsp.config / vim.lsp.enable for LSPs.

-- ============================================================================
-- 1. Leader & Core Options
-- ============================================================================
vim.g.mapleader = " "
vim.g.maplocalleader = " "
vim.g.autoformat = true

local opt = vim.opt
opt.number = true
opt.relativenumber = true
opt.clipboard = "unnamedplus"
opt.undofile = true
opt.ignorecase = true
opt.smartcase = true
opt.signcolumn = "yes"
opt.splitright = true
opt.splitbelow = true
opt.termguicolors = true
opt.cursorline = true
opt.scrolloff = 8
opt.sidescrolloff = 8
opt.updatetime = 250
opt.timeoutlen = 300
opt.expandtab = true
opt.shiftwidth = 2
opt.tabstop = 2
opt.smartindent = true
opt.wrap = false
opt.inccommand = "nosplit"
opt.confirm = true
opt.completeopt = { "menu", "menuone", "noselect" }

-- Clean Windows shell handling (prefer PowerShell 7 if installed, else Windows PowerShell)
if vim.fn.has("win32") == 1 or vim.fn.has("win64") == 1 then
  local pwsh = vim.fn.executable("pwsh") == 1 and "pwsh" or "powershell"
  opt.shell = pwsh
  opt.shellcmdflag =
    "-NoLogo -NoProfile -ExecutionPolicy RemoteSigned -Command [Console]::InputEncoding=[Console]::OutputEncoding=[System.Text.UTF8Encoding]::new();$PSDefaultParameterValues['Out-File:Encoding']='utf8';Remove-Alias -Force -ErrorAction SilentlyContinue tee;"
  opt.shellredir = '2>&1 | %%{ "$_" } | Out-File %s; exit $LastExitCode'
  opt.shellpipe = '2>&1 | %%{ "$_" } | tee %s; exit $LastExitCode'
  opt.shellquote = ""
  opt.shellxquote = ""
end

-- Active-window-only cursorline
local cursorline_group = vim.api.nvim_create_augroup("ActiveWindowCursorline", { clear = true })
vim.api.nvim_create_autocmd({ "WinEnter", "BufEnter" }, {
  group = cursorline_group,
  callback = function()
    vim.wo.cursorline = true
  end,
})
vim.api.nvim_create_autocmd("WinLeave", {
  group = cursorline_group,
  callback = function()
    vim.wo.cursorline = false
  end,
})

-- Yank highlight flash
vim.api.nvim_create_autocmd("TextYankPost", {
  group = vim.api.nvim_create_augroup("YankHighlight", { clear = true }),
  callback = function()
    vim.hl.on_yank({ timeout = 150 })
  end,
})

-- ============================================================================
-- 2. PackChanged Hook (MUST be registered BEFORE vim.pack.add)
-- ============================================================================
vim.api.nvim_create_autocmd("PackChanged", {
  group = vim.api.nvim_create_augroup("UserPackHooks", { clear = true }),
  callback = function(ev)
    local name, kind = ev.data.spec.name, ev.data.kind
    if name == "nvim-treesitter" and (kind == "install" or kind == "update") then
      if not ev.data.active then
        vim.cmd.packadd("nvim-treesitter")
      end
      pcall(vim.cmd, "TSUpdate")
    end
  end,
})

-- ============================================================================
-- 3. Plugins (Built-in vim.pack -> generates nvim-pack-lock.json)
-- ============================================================================
local function gh(repo)
  return "https://github.com/" .. repo
end

vim.pack.add({
  -- Theme & UI
  gh("folke/tokyonight.nvim"),
  gh("echasnovski/mini.icons"),
  gh("echasnovski/mini.statusline"),

  -- Explorer, Picker, LazyGit & Buffer Deletion
  gh("folke/snacks.nvim"),

  -- Editing & Text Objects (native gc/gcc used for comments)
  gh("echasnovski/mini.ai"),
  gh("echasnovski/mini.surround"),
  gh("echasnovski/mini.pairs"),

  -- Treesitter (main branch for Neovim 0.12+)
  { src = gh("nvim-treesitter/nvim-treesitter"), version = "main" },

  -- LSP & Formatting
  gh("neovim/nvim-lspconfig"),
  gh("mason-org/mason.nvim"),
  gh("mason-org/mason-lspconfig.nvim"),
  gh("stevearc/conform.nvim"),

  -- Completion & Snippets (pinned ^1 so blink.cmp fetches prebuilt Rust binary)
  { src = gh("saghen/blink.cmp"), version = vim.version.range("^1") },
  gh("rafamadriz/friendly-snippets"),

  -- AI Code Review & Git Diffs
  gh("echasnovski/mini.diff"),

  -- Discovery / Hints
  gh("folke/which-key.nvim"),
})

-- ============================================================================
-- 4. Theme & UI
-- ============================================================================
require("tokyonight").setup({
  style = "night",
  transparent = false,
  terminal_colors = true,
})
vim.cmd.colorscheme("tokyonight")

local mini_icons = require("mini.icons")
mini_icons.setup()
mini_icons.mock_nvim_web_devicons()

require("mini.statusline").setup({ use_icons = true })

-- ============================================================================
-- 5. Explorer, Picker, LazyGit & Buffer Management (snacks.nvim)
-- ============================================================================
require("snacks").setup({
  explorer = { enabled = true, replace_netrw = true },
  picker = {
    enabled = true,
    sources = {
      files = { hidden = true },
      grep = { hidden = true },
      explorer = { hidden = true },
    },
  },
  lazygit = { enabled = true },
  bufdelete = { enabled = true },
  notifier = { enabled = true },
})

-- ============================================================================
-- 6. Editing, Text Objects & Git Diff Review
-- ============================================================================
require("mini.ai").setup({ n_lines = 500 })

-- Use `gs*` mappings so native Vim `s` motion is preserved; visual `<leader>s`
-- is mapped in lua/keymaps.lua.
require("mini.surround").setup({
  mappings = {
    add = "gsa",
    delete = "gsd",
    replace = "gsr",
    find = "gsf",
    find_left = "gsF",
    highlight = "gsh",
    update_n_lines = "gsn",
  },
})

require("mini.pairs").setup()

-- Inline git hunk signs + toggleable overlay for reviewing agent edits cleanly
require("mini.diff").setup({
  view = {
    style = "sign",
    signs = { add = "▎", change = "▎", delete = "▁" },
  },
  mappings = {
    apply = "gh",
    reset = "gH",
    textobject = "gh",
    -- Managed centrally in lua/keymaps.lua (]c / [c)
    goto_first = "",
    goto_prev = "",
    goto_next = "",
    goto_last = "",
  },
})

-- ============================================================================
-- 7. Treesitter (Neovim 0.12 native highlighting + parser management)
-- ============================================================================
local ts_parsers = {
  "typescript",
  "tsx",
  "javascript",
  "sql",
  "yaml",
  "terraform",
  "hcl",
  "python",
  "gdscript",
  "bash",
  "cpp",
  "c",
  "lua",
  "c_sharp",
  "json",
  "markdown",
  "regex",
  "vim",
  "vimdoc",
}

local ts = require("nvim-treesitter")
ts.setup({})

if vim.fn.executable("tree-sitter") == 1 then
  local ok_installed, installed = pcall(ts.get_installed)
  if ok_installed and type(installed) == "table" then
    local missing = vim.tbl_filter(function(lang)
      return not vim.tbl_contains(installed, lang)
    end, ts_parsers)
    if #missing > 0 then
      ts.install(missing)
    end
  end
end

vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("NativeTreesitter", { clear = true }),
  callback = function(ev)
    if pcall(vim.treesitter.start, ev.buf) then
      vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
    end
  end,
})

-- ============================================================================
-- 8. Completion & Snippets (blink.cmp + friendly-snippets + playwright.json)
-- ============================================================================
local blink = require("blink.cmp")
blink.setup({
  keymap = {
    preset = "default",
    -- With preselect = false, <CR> only accepts when an item is explicitly selected.
    ["<CR>"] = { "accept", "fallback" },
  },
  appearance = {
    nerd_font_variant = "mono",
  },
  completion = {
    documentation = { auto_show = true, auto_show_delay_ms = 200 },
    list = {
      selection = {
        preselect = false,
        auto_insert = false,
      },
    },
  },
  cmdline = {
    enabled = true,
    keymap = { preset = "cmdline" },
    completion = {
      menu = { auto_show = true },
      list = {
        selection = {
          preselect = false,
          auto_insert = true,
        },
      },
    },
  },
  sources = {
    default = { "lsp", "path", "snippets", "buffer" },
    providers = {
      snippets = {
        opts = {
          friendly_snippets = true,
          search_paths = { vim.fn.stdpath("config") .. "/snippets" },
          extended_filetypes = {
            typescript = { "playwright" },
            typescriptreact = { "playwright" },
            javascript = { "playwright" },
            javascriptreact = { "playwright" },
          },
        },
      },
    },
  },
  fuzzy = {
    implementation = "prefer_rust_with_warning",
  },
})

-- ============================================================================
-- 9. Lazy On-Demand LSPs (Mason + Native vim.lsp.config / vim.lsp.enable)
-- ============================================================================
-- Add or remove Mason-managed LSP servers in this single list:
local lsp_servers = {
  -- Work
  "vtsls",
  "eslint",
  "sqls",
  "yamlls",
  "terraformls",
  "bashls",
  -- Personal / Learning
  "basedpyright",
  "ruff",
  "clangd",
  "lua_ls",
  "csharp_ls", -- Swap to native Roslyn later: replace "csharp_ls" with "roslyn_ls"
}

require("mason").setup()
require("mason-lspconfig").setup({
  ensure_installed = lsp_servers,
  automatic_enable = false, -- Enabled explicitly via vim.lsp.enable below
})

-- Auto-ensure formatters via mason-registry on startup (no extra plugin needed)
local mason_tools = {
  "stylua",
  "prettierd",
  "shfmt",
  "sql-formatter",
  "clang-format",
  "csharpier",
}

local mason_registry = require("mason-registry")
mason_registry.refresh(function()
  for _, name in ipairs(mason_tools) do
    local ok, pkg = pcall(mason_registry.get_package, name)
    if ok and not pkg:is_installed() then
      pkg:install()
    end
  end
end)

-- Share blink.cmp capabilities with all LSP servers
vim.lsp.config("*", {
  capabilities = blink.get_lsp_capabilities(),
})

-- Lua: recognize Neovim `vim` global and plugin globals
vim.lsp.config("lua_ls", {
  settings = {
    Lua = {
      runtime = { version = "LuaJIT" },
      diagnostics = { globals = { "vim", "Snacks", "MiniSurround", "MiniDiff" } },
      workspace = { checkThirdParty = false },
      telemetry = { enable = false },
    },
  },
})

-- ESLint: activate ONLY when an ESLint config file exists in the project
local eslint_configs = {
  ".eslintrc",
  ".eslintrc.js",
  ".eslintrc.cjs",
  ".eslintrc.json",
  ".eslintrc.yaml",
  ".eslintrc.yml",
  "eslint.config.js",
  "eslint.config.mjs",
  "eslint.config.cjs",
  "eslint.config.ts",
  "eslint.config.mts",
  "eslint.config.cts",
}
vim.lsp.config("eslint", {
  root_dir = function(bufnr, on_dir)
    local root = vim.fs.root(bufnr, eslint_configs)
    if root then
      on_dir(root)
    end
  end,
})

-- Godot (GDScript): connect natively over TCP to running Godot editor (NOT Mason)
vim.lsp.config("gdscript", {
  cmd = vim.lsp.rpc.connect("127.0.0.1", tonumber(os.getenv("GDScript_Port")) or 6005),
  filetypes = { "gd", "gdscript", "gdscript3" },
  root_markers = { "project.godot", ".git" },
})

-- Filetype-triggered activation (servers stay dormant until matching file opens)
vim.lsp.enable(lsp_servers)
vim.lsp.enable("gdscript")

vim.diagnostic.config({
  severity_sort = true,
  float = { border = "rounded", source = "if_many" },
  virtual_text = { spacing = 2, prefix = "●" },
})

-- ============================================================================
-- 10. Formatting (conform.nvim + :ToggleFormat)
-- ============================================================================
require("conform").setup({
  formatters_by_ft = {
    typescript = { "prettierd", "prettier", stop_after_first = true },
    typescriptreact = { "prettierd", "prettier", stop_after_first = true },
    javascript = { "prettierd", "prettier", stop_after_first = true },
    javascriptreact = { "prettierd", "prettier", stop_after_first = true },
    json = { "prettierd", "prettier", stop_after_first = true },
    yaml = { "prettierd", "prettier", stop_after_first = true },
    markdown = { "prettierd", "prettier", stop_after_first = true },
    python = { "ruff_organize_imports", "ruff_format" },
    lua = { "stylua" },
    terraform = { "terraform_fmt" },
    hcl = { "terraform_fmt" },
    sh = { "shfmt" },
    bash = { "shfmt" },
    sql = { "sql_formatter" },
    c = { "clang-format" },
    cpp = { "clang-format" },
    cs = { "csharpier" },
  },
  format_on_save = function()
    if not vim.g.autoformat then
      return nil
    end
    return { timeout_ms = 1000, lsp_format = "fallback" }
  end,
})

vim.api.nvim_create_user_command("ToggleFormat", function()
  vim.g.autoformat = not vim.g.autoformat
  vim.notify(
    "Format-on-save: " .. (vim.g.autoformat and "ON" or "OFF"),
    vim.log.levels.INFO
  )
end, { desc = "Toggle format-on-save (conform.nvim)" })

-- ============================================================================
-- 11. Floating "My Hints" Cheatsheet (<leader>?) & Keymaps Wiring
-- ============================================================================
local keymaps = require("keymaps")

local function format_mode(mode)
  if type(mode) == "table" then
    return table.concat(mode, ", ")
  end
  return tostring(mode or "")
end

local function pad_right(str, width)
  local pad = width - vim.fn.strdisplaywidth(str)
  if pad <= 0 then
    return str
  end
  return str .. string.rep(" ", pad)
end

local function open_hints()
  local entries = keymaps.active_entries()

  -- Group by category while preserving declaration order
  local categories = {}
  local grouped = {}
  local key_w, mode_w, desc_w = 3, 4, 6 -- minimum widths for "Key", "Mode", "Action"

  for _, entry in ipairs(entries) do
    local cat = entry.category or "General"
    if not grouped[cat] then
      grouped[cat] = {}
      categories[#categories + 1] = cat
    end
    local m = format_mode(entry.mode)
    key_w = math.max(key_w, vim.fn.strdisplaywidth(entry.lhs))
    mode_w = math.max(mode_w, vim.fn.strdisplaywidth(m))
    desc_w = math.max(desc_w, vim.fn.strdisplaywidth(entry.desc))
    grouped[cat][#grouped[cat] + 1] = { lhs = entry.lhs, mode = m, desc = entry.desc }
  end

  local lines = {}
  local highlights = {} -- { line_idx (0-based), hl_group, col_start, col_end }

  local header = string.format(
    "  %s │ %s │ %s",
    pad_right("Key", key_w),
    pad_right("Mode", mode_w),
    "Action"
  )
  local rule = "  "
    .. string.rep("─", key_w)
    .. "─┼─"
    .. string.rep("─", mode_w)
    .. "─┼─"
    .. string.rep("─", desc_w)

  lines[#lines + 1] = header
  highlights[#highlights + 1] = { 0, "Title", 0, -1 }
  lines[#lines + 1] = rule
  highlights[#highlights + 1] = { 1, "Comment", 0, -1 }

  for _, cat in ipairs(categories) do
    lines[#lines + 1] = ""
    local cat_idx = #lines
    lines[#lines + 1] = "  " .. cat
    highlights[#highlights + 1] = { cat_idx, "Statement", 0, -1 }

    for _, item in ipairs(grouped[cat]) do
      local row_idx = #lines
      local k = pad_right(item.lhs, key_w)
      local m = pad_right(item.mode, mode_w)
      lines[#lines + 1] = string.format("  %s │ %s │ %s", k, m, item.desc)
      highlights[#highlights + 1] = { row_idx, "Special", 2, 2 + #k }
      highlights[#highlights + 1] = { row_idx, "Type", 2 + #k + 5, 2 + #k + 5 + #m }
    end
  end

  lines[#lines + 1] = ""
  local footer_idx = #lines
  lines[#lines + 1] = "  Press q or <Esc> to close"
  highlights[#highlights + 1] = { footer_idx, "Comment", 0, -1 }

  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].swapfile = false
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false

  local ns = vim.api.nvim_create_namespace("MyHints")
  for _, hl in ipairs(highlights) do
    local line_idx, group, col_start, col_end = hl[1], hl[2], hl[3], hl[4]
    local ext_opts = { hl_group = group }
    if col_end == -1 then
      ext_opts.end_row = line_idx
      ext_opts.end_col = #lines[line_idx + 1]
    else
      ext_opts.end_row = line_idx
      ext_opts.end_col = col_end
    end
    vim.api.nvim_buf_set_extmark(buf, ns, line_idx, col_start, ext_opts)
  end

  local max_line_w = 0
  for _, l in ipairs(lines) do
    max_line_w = math.max(max_line_w, vim.fn.strdisplaywidth(l))
  end

  local width = math.min(max_line_w + 4, math.floor(vim.o.columns * 0.85))
  local height = math.min(#lines, math.floor(vim.o.lines * 0.80))
  local row = math.floor((vim.o.lines - height) / 2) - 1
  local col = math.floor((vim.o.columns - width) / 2)

  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    row = math.max(row, 0),
    col = math.max(col, 0),
    style = "minimal",
    border = "rounded",
    title = " My Hints ",
    title_pos = "center",
  })
  vim.wo[win].cursorline = false

  local function close()
    if vim.api.nvim_win_is_valid(win) then
      vim.api.nvim_win_close(win, true)
    end
  end
  vim.keymap.set("n", "q", close, { buffer = buf, silent = true, nowait = true })
  vim.keymap.set("n", "<Esc>", close, { buffer = buf, silent = true, nowait = true })
end

-- Register all global keymaps from lua/keymaps.lua
keymaps.setup({ open_hints = open_hints })

-- Register buffer-local LSP keymaps on LspAttach
vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("UserLspKeymaps", { clear = true }),
  callback = function(ev)
    keymaps.setup_lsp(ev.buf)
  end,
})

-- ============================================================================
-- 12. Discovery (which-key.nvim)
-- ============================================================================
local wk = require("which-key")
wk.setup({
  delay = 250,
  win = { border = "rounded" },
})
wk.add({
  { "<leader>b", group = "Buffers" },
  { "<leader>c", group = "Code / Copy" },
  { "<leader>f", group = "Files / Focus" },
  { "<leader>g", group = "Git" },
  { "<leader>t", group = "Terminal" },
  { "<leader>y", group = "Yank" },
})
