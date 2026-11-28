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
  gh("rebelot/kanagawa.nvim"),
  gh("echasnovski/mini.icons"),
  gh("echasnovski/mini.statusline"),
  gh("echasnovski/mini.tabline"),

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
  gh("mfussenegger/nvim-jdtls"),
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
-- 4. Theme & UI (Kanagawa Dragon Dark / Kanagawa Lotus Light)
-- ============================================================================
require("kanagawa").setup({
  transparent = true,
  terminal_colors = true,
  theme = "dragon",
  background = {
    dark = "dragon",
    light = "lotus",
  },
  colors = {
    theme = {
      all = {
        ui = {
          bg_gutter = "none",
        },
      },
    },
  },
  overrides = function(colors)
    local theme = colors.theme
    local float_border = (theme.ui and theme.ui.float and theme.ui.float.fg_border) or "#716e61"
    local special = (theme.ui and theme.ui.special) or "#c4b28a"
    return {
      NormalFloat = { bg = "none" },
      FloatBorder = { bg = "none", fg = float_border },
      FloatTitle = { bg = "none", fg = special, bold = true },
      NormalDark = { fg = theme.ui.fg_dim, bg = "none" },
      Pmenu = { fg = theme.ui.shade0, bg = theme.ui.bg_p1 },
      PmenuSel = { fg = "none", bg = theme.ui.bg_p2 },
      PmenuSbar = { bg = theme.ui.bg_m1 },
      PmenuThumb = { bg = theme.ui.bg_p2 },
      SnacksPickerNormal = { bg = "none" },
      SnacksPickerBorder = { bg = "none", fg = float_border },
      SnacksPickerTitle = { bg = "none", fg = special, bold = true },
      WhichKeyNormal = { bg = "none" },
      WhichKeyBorder = { bg = "none", fg = float_border },
      TabLineFill = { bg = "none" },
      MiniTablineFill = { bg = "none" },
      MiniTablineCurrent = { fg = theme.ui.fg, bg = theme.ui.bg_p2, bold = true },
      MiniTablineModifiedCurrent = { fg = special, bg = theme.ui.bg_p2, bold = true },
      MiniTablineVisible = { fg = theme.ui.fg_dim, bg = theme.ui.bg_p1 },
      MiniTablineModifiedVisible = { fg = special, bg = theme.ui.bg_p1 },
      MiniTablineHidden = { fg = theme.ui.fg_dim, bg = "none" },
      MiniTablineModifiedHidden = { fg = special, bg = "none" },
      MiniTablineTabpagesection = { fg = theme.ui.bg, bg = special, bold = true },
    }
  end,
})

local applying_theme = false
local active_kanagawa_variant = nil

local function apply_kanagawa_theme()
  if applying_theme then
    return
  end
  local target = vim.o.background == "light" and "kanagawa-lotus" or "kanagawa-dragon"
  if active_kanagawa_variant == target and vim.g.colors_name == "kanagawa" then
    return
  end
  applying_theme = true
  local ok, err = pcall(function()
    vim.cmd.colorscheme(target)
    active_kanagawa_variant = target
  end)
  applying_theme = false
  if not ok then
    vim.notify("Failed to apply Kanagawa theme: " .. tostring(err), vim.log.levels.WARN)
  end
end

local last_os_bg = nil

local function parse_mac_appearance(res)
  if res and res.code == 0 and (res.stdout or ""):match("Dark") then
    return "dark"
  end
  return "light"
end

local function sync_mac_appearance(async)
  if vim.fn.has("mac") ~= 1 or vim.fn.executable("defaults") ~= 1 then
    return
  end
  local cmd = { "defaults", "read", "-g", "AppleInterfaceStyle" }
  if async then
    vim.system(cmd, { text = true }, function(res)
      local os_bg = parse_mac_appearance(res)
      if os_bg ~= last_os_bg then
        last_os_bg = os_bg
        vim.schedule(function()
          if vim.o.background ~= os_bg then
            vim.o.background = os_bg
          end
          apply_kanagawa_theme()
        end)
      end
    end)
  else
    local ok, res = pcall(function()
      return vim.system(cmd, { text = true }):wait(500)
    end)
    if ok and res then
      local os_bg = parse_mac_appearance(res)
      last_os_bg = os_bg
      vim.o.background = os_bg
    end
  end
end

local theme_group = vim.api.nvim_create_augroup("KanagawaAutoTheme", { clear = true })
vim.api.nvim_create_autocmd("OptionSet", {
  group = theme_group,
  pattern = "background",
  nested = true,
  callback = apply_kanagawa_theme,
})

vim.api.nvim_create_autocmd("ColorScheme", {
  group = theme_group,
  nested = true,
  callback = function(ev)
    if applying_theme then
      return
    end
    local name = ev.match or vim.g.colors_name or ""
    if name:match("^kanagawa") then
      active_kanagawa_variant = vim.o.background == "light" and "kanagawa-lotus" or "kanagawa-dragon"
    end
  end,
})

if vim.fn.has("mac") == 1 then
  vim.api.nvim_create_autocmd("FocusGained", {
    group = theme_group,
    callback = function()
      sync_mac_appearance(true)
    end,
  })
end

sync_mac_appearance(false)
apply_kanagawa_theme()

local mini_icons = require("mini.icons")
mini_icons.setup()
mini_icons.mock_nvim_web_devicons()

-- mini.statusline and mini.tabline derive highlights from the active colorscheme
require("mini.statusline").setup({ use_icons = true })
require("mini.tabline").setup({ show_icons = true, tabpage_section = "right" })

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
  lazygit = {
    enabled = true,
    configure = true,
    theme = {
      activeBorderColor = { fg = "MatchParen", bold = true },
      inactiveBorderColor = { fg = "FloatBorder" },
      selectedLineBgColor = { bg = "Visual" },
      optionsTextColor = { fg = "Function" },
      unstagedChangesColor = { fg = "DiagnosticError" },
      defaultFgColor = { fg = "Normal" },
    },
    win = {
      border = "rounded",
      wo = {
        winhighlight = "NormalFloat:NormalFloat,FloatBorder:FloatBorder",
      },
    },
  },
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
  "java",
  "xml",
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

-- Auto-ensure formatters & special LSPs via mason-registry on startup (no extra plugin needed)
-- Note: jdtls is installed here and launched on-demand by nvim-jdtls on FileType java
-- (do NOT add jdtls to lsp_servers above or two jdtls instances will attach).
local mason_tools = {
  "jdtls",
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

-- Java (Eclipse JDTLS via nvim-jdtls): lazy FileType-triggered setup with per-project
-- workspace cache, automatic Lombok support, decompiled JAR navigation, and refactorings.
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("UserJavaLsp", { clear = true }),
  pattern = "java",
  callback = function(ev)
    local ok_jdtls, jdtls = pcall(require, "jdtls")
    if not ok_jdtls then
      return
    end

    local jdtls_bin = vim.fn.exepath("jdtls")
    if jdtls_bin == "" then
      vim.notify("jdtls not installed yet — check :Mason (requires JDK 21+)", vim.log.levels.WARN)
      return
    end

    local root_dir = vim.fs.root(ev.buf, {
      "mvnw",
      "gradlew",
      "pom.xml",
      "build.gradle",
      "build.gradle.kts",
      "settings.gradle",
      "settings.gradle.kts",
      ".git",
    }) or vim.fn.fnamemodify(vim.api.nvim_buf_get_name(ev.buf), ":p:h")

    local project_name = vim.fn.fnamemodify(root_dir, ":t")
      .. "-"
      .. vim.fn.sha256(root_dir):sub(1, 12)
    local jdtls_cache = vim.fn.stdpath("cache") .. "/jdtls"
    local config_dir = jdtls_cache .. "/config/" .. project_name
    local workspace_dir = jdtls_cache .. "/workspace/" .. project_name

    local cmd = {
      jdtls_bin,
      "-configuration",
      config_dir,
      "-data",
      workspace_dir,
    }

    -- Attach Lombok automatically if bundled by Mason's jdtls package
    local mason_root = vim.env.MASON or (vim.fn.stdpath("data") .. "/mason")
    for _, candidate in ipairs({
      mason_root .. "/share/jdtls/lombok.jar",
      mason_root .. "/packages/jdtls/lombok.jar",
    }) do
      if vim.uv.fs_stat(candidate) then
        cmd[#cmd + 1] = "--jvm-arg=-javaagent:" .. candidate
        break
      end
    end

    local extended_caps = vim.deepcopy(jdtls.extendedClientCapabilities or {})
    extended_caps.classFileContentsSupport = true
    extended_caps.resolveAdditionalTextEditsSupport = true

    jdtls.start_or_attach({
      cmd = cmd,
      root_dir = root_dir,
      capabilities = blink.get_lsp_capabilities(),
      init_options = {
        extendedClientCapabilities = extended_caps,
        bundles = {},
      },
      settings = {
        java = {
          eclipse = { downloadSources = true },
          maven = { downloadSources = true },
          configuration = {
            updateBuildConfiguration = "interactive",
            -- Optional: register additional JDKs for projects targeting older Java versions:
            -- runtimes = {
            --   { name = "JavaSE-17", path = "/path/to/jdk-17" },
            --   { name = "JavaSE-21", path = "/path/to/jdk-21" },
            -- },
          },
          signatureHelp = { enabled = true },
          contentProvider = { preferred = "fernflower" },
          implementationsCodeLens = { enabled = true },
          referencesCodeLens = { enabled = true },
          references = { includeDecompiledSources = true },
          inlayHints = { parameterNames = { enabled = "all" } },
          completion = {
            favoriteStaticMembers = {
              "org.hamcrest.MatcherAssert.assertThat",
              "org.hamcrest.Matchers.*",
              "org.hamcrest.CoreMatchers.*",
              "org.junit.jupiter.api.Assertions.*",
              "java.util.Objects.requireNonNull",
              "java.util.Objects.requireNonNullElse",
              "org.mockito.Mockito.*",
            },
            importOrder = { "java", "javax", "com", "org" },
          },
          sources = {
            organizeImports = {
              starThreshold = 9999,
              staticStarThreshold = 9999,
            },
          },
          codeGeneration = {
            toString = {
              template = "${object.className}{${member.name()}=${member.value}, ${otherMembers}}",
            },
            useBlocks = true,
          },
          format = { enabled = true },
        },
      },
    })
  end,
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
    -- java uses jdtls built-in formatter via lsp_format = "fallback"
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
    local client = ev.data and ev.data.client_id and vim.lsp.get_client_by_id(ev.data.client_id) or nil
    keymaps.setup_lsp(ev.buf, client)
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
  { "<leader>u", group = "UI / Theme" },
  { "<leader>y", group = "Yank" },
})
