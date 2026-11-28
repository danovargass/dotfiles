-- Single source of truth for all custom keymaps AND the <leader>? "My Hints" popup.
-- Each entry supports:
--   mode      : string | string[]  (e.g. "n", "i", "x", "t", { "n", "x" })
--   lhs       : string             (key sequence)
--   rhs       : string | function? (omit with info_only = true for cheatsheet-only hints)
--   desc      : string             (shown in which-key and <leader>? popup)
--   category  : string             (grouping header in <leader>? popup)
--   os        : "mac" | "win" | "linux"? (optional OS guard)
--   lsp       : boolean | string?  (true => all LSPs; "<client>" => only that LSP on LspAttach)
--   info_only : boolean?           (true => displayed in <leader>? without remapping)
--   opts      : table?             (extra vim.keymap.set options)

local M = {}

local handlers = {}

local function matches_os(os_tag)
  if not os_tag then
    return true
  end
  if os_tag == "mac" then
    return vim.fn.has("mac") == 1
  elseif os_tag == "win" then
    return vim.fn.has("win32") == 1 or vim.fn.has("win64") == 1
  elseif os_tag == "linux" then
    return vim.fn.has("unix") == 1 and vim.fn.has("mac") == 0
  end
  return false
end

local function exit_visual_mode()
  local esc = vim.api.nvim_replace_termcodes("<Esc>", true, false, true)
  vim.api.nvim_feedkeys(esc, "nx", false)
end

local function relative_buf_path()
  local name = vim.api.nvim_buf_get_name(0)
  if name == "" then
    return nil
  end
  local rel = vim.fn.fnamemodify(name, ":.")
  return (rel:gsub("\\", "/"))
end

local function visual_line_range()
  local s = vim.fn.line("v")
  local e = vim.fn.line(".")
  if s > e then
    s, e = e, s
  end
  return s, e
end

local function copy_to_clipboard(text, label)
  vim.fn.setreg("+", text)
  vim.fn.setreg('"', text)
  vim.notify(label, vim.log.levels.INFO)
end

local function yank_file_ref()
  local rel = relative_buf_path()
  if not rel then
    vim.notify("Buffer has no file path", vim.log.levels.WARN)
    return
  end

  local mode = vim.fn.mode()
  local ref
  if mode:match("[vV\22]") then
    local s, e = visual_line_range()
    ref = s == e and string.format("%s:%d", rel, s) or string.format("%s:%d-%d", rel, s, e)
    exit_visual_mode()
  else
    ref = string.format("%s:%d", rel, vim.fn.line("."))
  end

  copy_to_clipboard(ref, "Copied: " .. ref)
end

local function copy_agent_code_block()
  local rel = relative_buf_path() or "[unnamed]"
  local s, e = visual_line_range()
  local lines = vim.api.nvim_buf_get_lines(0, s - 1, e, false)
  local loc = s == e and string.format("%s:%d", rel, s) or string.format("%s:%d-%d", rel, s, e)
  local ft = vim.bo.filetype or ""

  local block = table.concat({
    "`" .. loc .. "`",
    "```" .. ft,
    table.concat(lines, "\n"),
    "```",
  }, "\n")

  exit_visual_mode()
  copy_to_clipboard(block, "Copied code block: " .. loc)
end

local function focus_mode()
  if _G.Snacks and Snacks.picker then
    for _, explorer in ipairs(Snacks.picker.get({ source = "explorer" })) do
      explorer:close()
    end
  end
  pcall(vim.cmd, "cclose")
  pcall(vim.cmd, "lclose")
  pcall(vim.cmd, "only")
end

M.entries = {
  -- =========================================================================
  -- Core / Navigation
  -- =========================================================================
  {
    mode = "i",
    lhs = "jj",
    rhs = "<Esc>",
    desc = "Exit insert mode",
    category = "Core / Navigation",
  },
  {
    mode = "i",
    lhs = "jk",
    rhs = "<Esc>",
    desc = "Exit insert mode",
    category = "Core / Navigation",
  },
  {
    mode = "n",
    lhs = ";",
    rhs = ":",
    desc = "Enter command mode",
    category = "Core / Navigation",
  },
  {
    mode = "n",
    lhs = "<S-h>",
    rhs = "<cmd>bprevious<CR>",
    desc = "Previous buffer",
    category = "Core / Navigation",
  },
  {
    mode = "n",
    lhs = "<S-l>",
    rhs = "<cmd>bnext<CR>",
    desc = "Next buffer",
    category = "Core / Navigation",
  },
  {
    mode = "n",
    lhs = "<C-h>",
    rhs = "<C-w>h",
    desc = "Focus left window / explorer",
    category = "Core / Navigation",
  },
  {
    mode = "n",
    lhs = "<C-j>",
    rhs = "<C-w>j",
    desc = "Focus lower window",
    category = "Core / Navigation",
  },
  {
    mode = "n",
    lhs = "<C-k>",
    rhs = "<C-w>k",
    desc = "Focus upper window",
    category = "Core / Navigation",
  },
  {
    mode = "n",
    lhs = "<C-l>",
    rhs = "<C-w>l",
    desc = "Focus right window",
    category = "Core / Navigation",
  },

  -- =========================================================================
  -- Files, Search & Layout
  -- =========================================================================
  {
    mode = "n",
    lhs = "<leader>e",
    rhs = function()
      Snacks.explorer()
    end,
    desc = "Toggle file explorer",
    category = "Files, Search & Layout",
  },
  {
    mode = "n",
    lhs = "<leader>f",
    rhs = function()
      Snacks.picker.files({ hidden = true })
    end,
    desc = "Fuzzy find files",
    category = "Files, Search & Layout",
  },
  {
    mode = "n",
    lhs = "g/",
    rhs = function()
      Snacks.picker.grep({ hidden = true })
    end,
    desc = "Project-wide live grep",
    category = "Files, Search & Layout",
  },
  {
    mode = "n",
    lhs = "<leader>r",
    rhs = ":%s//gc<Left><Left><Left>",
    desc = "Interactive search & replace (buffer)",
    category = "Files, Search & Layout",
    opts = { silent = false },
  },
  {
    mode = "n",
    lhs = "<leader>bd",
    rhs = function()
      Snacks.bufdelete()
    end,
    desc = "Close active buffer (keep layout)",
    category = "Files, Search & Layout",
  },
  {
    mode = "n",
    lhs = "<leader>bo",
    rhs = function()
      Snacks.bufdelete.other()
    end,
    desc = "Close all other buffers",
    category = "Files, Search & Layout",
  },
  {
    mode = "n",
    lhs = "<leader>fs",
    rhs = focus_mode,
    desc = "Focus mode (close sidebars & splits)",
    category = "Files, Search & Layout",
  },

  -- =========================================================================
  -- Editing & Surround
  -- =========================================================================
  {
    mode = "x",
    lhs = "<leader>s",
    rhs = ":<C-u>lua MiniSurround.add('visual')<CR>",
    desc = "Add surround around visual selection",
    category = "Editing & Surround",
  },
  {
    mode = { "n", "x" },
    lhs = "gc / gcc",
    desc = "Toggle comment (native Neovim)",
    category = "Editing & Surround",
    info_only = true,
  },
  {
    mode = "o",
    lhs = "ciq / dab",
    desc = "Change inside quotes / delete around brackets (mini.ai)",
    category = "Editing & Surround",
    info_only = true,
  },
  {
    mode = "n",
    lhs = "gsa / gsd / gsr",
    desc = "Add / delete / replace surround (mini.surround)",
    category = "Editing & Surround",
    info_only = true,
  },

  -- =========================================================================
  -- Git & Agent Code-Review Workflow
  -- =========================================================================
  {
    mode = "n",
    lhs = "<leader>g",
    rhs = function()
      Snacks.lazygit()
    end,
    desc = "Open LazyGit float",
    category = "Git & Agent Review",
  },
  {
    mode = "n",
    lhs = "<leader>gd",
    rhs = function()
      require("mini.diff").toggle_overlay(0)
    end,
    desc = "Toggle inline diff overlay",
    category = "Git & Agent Review",
  },
  {
    mode = "n",
    lhs = "]c",
    rhs = function()
      require("mini.diff").goto_hunk("next")
    end,
    desc = "Next git hunk",
    category = "Git & Agent Review",
  },
  {
    mode = "n",
    lhs = "[c",
    rhs = function()
      require("mini.diff").goto_hunk("prev")
    end,
    desc = "Previous git hunk",
    category = "Git & Agent Review",
  },
  {
    mode = { "n", "x" },
    lhs = "<leader>yf",
    rhs = yank_file_ref,
    desc = "Copy relative filepath:line(-end)",
    category = "Git & Agent Review",
  },
  {
    mode = "x",
    lhs = "<leader>cc",
    rhs = copy_agent_code_block,
    desc = "Copy selection as Markdown block for AI",
    category = "Git & Agent Review",
  },

  -- =========================================================================
  -- LSP (Buffer-Local on LspAttach)
  -- =========================================================================
  {
    mode = "n",
    lhs = "gd",
    rhs = function()
      vim.lsp.buf.definition()
    end,
    desc = "Go to definition",
    category = "LSP (Buffer-Local)",
    lsp = true,
  },
  {
    mode = "n",
    lhs = "gr",
    rhs = function()
      vim.lsp.buf.references()
    end,
    desc = "List references",
    category = "LSP (Buffer-Local)",
    lsp = true,
  },
  {
    mode = "n",
    lhs = "K",
    rhs = function()
      vim.lsp.buf.hover()
    end,
    desc = "Hover documentation",
    category = "LSP (Buffer-Local)",
    lsp = true,
  },
  {
    mode = "n",
    lhs = "<leader>cr",
    rhs = function()
      vim.lsp.buf.rename()
    end,
    desc = "Rename symbol",
    category = "LSP (Buffer-Local)",
    lsp = true,
  },
  {
    mode = { "n", "x" },
    lhs = "<leader>ca",
    rhs = function()
      vim.lsp.buf.code_action()
    end,
    desc = "Code action",
    category = "LSP (Buffer-Local)",
    lsp = true,
  },
  {
    mode = "n",
    lhs = "]d",
    rhs = function()
      vim.diagnostic.jump({ count = 1, float = true })
    end,
    desc = "Next diagnostic",
    category = "LSP (Buffer-Local)",
    lsp = true,
  },
  {
    mode = "n",
    lhs = "[d",
    rhs = function()
      vim.diagnostic.jump({ count = -1, float = true })
    end,
    desc = "Previous diagnostic",
    category = "LSP (Buffer-Local)",
    lsp = true,
  },

  -- =========================================================================
  -- Java (Buffer-Local on jdtls attach)
  -- =========================================================================
  {
    mode = "n",
    lhs = "<leader>co",
    rhs = function()
      require("jdtls").organize_imports()
    end,
    desc = "Java: Organize imports",
    category = "Java (jdtls)",
    lsp = "jdtls",
  },
  {
    mode = "n",
    lhs = "<leader>cv",
    rhs = function()
      require("jdtls").extract_variable()
    end,
    desc = "Java: Extract variable",
    category = "Java (jdtls)",
    lsp = "jdtls",
  },
  {
    mode = "x",
    lhs = "<leader>cv",
    rhs = "<Esc><Cmd>lua require('jdtls').extract_variable(true)<CR>",
    desc = "Java: Extract variable (selection)",
    category = "Java (jdtls)",
    lsp = "jdtls",
  },
  {
    mode = "n",
    lhs = "<leader>cC",
    rhs = function()
      require("jdtls").extract_constant()
    end,
    desc = "Java: Extract constant",
    category = "Java (jdtls)",
    lsp = "jdtls",
  },
  {
    mode = "x",
    lhs = "<leader>cC",
    rhs = "<Esc><Cmd>lua require('jdtls').extract_constant(true)<CR>",
    desc = "Java: Extract constant (selection)",
    category = "Java (jdtls)",
    lsp = "jdtls",
  },
  {
    mode = "x",
    lhs = "<leader>cm",
    rhs = "<Esc><Cmd>lua require('jdtls').extract_method(true)<CR>",
    desc = "Java: Extract method (selection)",
    category = "Java (jdtls)",
    lsp = "jdtls",
  },

  -- =========================================================================
  -- Fallback Terminal (for machines without Herdr)
  -- =========================================================================
  {
    mode = "n",
    lhs = "<leader>tv",
    rhs = function()
      vim.cmd("botright 80vsplit | terminal")
      vim.cmd("startinsert")
    end,
    desc = "Open 80-col vertical terminal split",
    category = "Fallback Terminal",
  },
  {
    mode = "t",
    lhs = "<C-w>h",
    rhs = [[<C-\><C-n><C-w>h]],
    desc = "Exit terminal mode & focus left window",
    category = "Fallback Terminal",
  },

  -- =========================================================================
  -- UI & Appearance
  -- =========================================================================
  {
    mode = "n",
    lhs = "<leader>ut",
    rhs = function()
      vim.o.background = vim.o.background == "dark" and "light" or "dark"
      vim.notify(
        "Theme: " .. (vim.o.background == "light" and "Kanagawa Lotus (light)" or "Kanagawa Dragon (dark)"),
        vim.log.levels.INFO
      )
    end,
    desc = "Toggle Dark/Light Theme",
    category = "UI & Appearance",
  },

  -- =========================================================================
  -- Personal Hints Popup
  -- =========================================================================
  {
    mode = "n",
    lhs = "<leader>?",
    rhs = function()
      if handlers.open_hints then
        handlers.open_hints()
      end
    end,
    desc = "Open My Hints cheatsheet",
    category = "Discovery / Hints",
  },

  -- =========================================================================
  -- OS-Specific Examples (uncomment & customize when needed)
  -- =========================================================================
  -- macOS-only example:
  -- {
  --   mode = "n",
  --   lhs = "<D-s>",
  --   rhs = "<cmd>w<CR>",
  --   desc = "Save file (macOS)",
  --   category = "OS-Specific",
  --   os = "mac",
  -- },

  -- Windows-only example:
  -- {
  --   mode = "n",
  --   lhs = "<C-s>",
  --   rhs = "<cmd>w<CR>",
  --   desc = "Save file (Windows)",
  --   category = "OS-Specific",
  --   os = "win",
  -- },
}

--- Return entries active on the current OS (preserving declaration order).
function M.active_entries()
  local result = {}
  for _, entry in ipairs(M.entries) do
    if matches_os(entry.os) then
      result[#result + 1] = entry
    end
  end
  return result
end

--- Register all global (non-LSP, non-info_only) keymaps for the current OS.
function M.setup(opts)
  handlers = opts or {}
  for _, entry in ipairs(M.active_entries()) do
    if not entry.info_only and not entry.lsp and entry.rhs ~= nil then
      local map_opts = vim.tbl_extend("force", { silent = true, desc = entry.desc }, entry.opts or {})
      vim.keymap.set(entry.mode, entry.lhs, entry.rhs, map_opts)
    end
  end
end

--- Register buffer-local LSP keymaps for the attached buffer.
function M.setup_lsp(bufnr, client)
  for _, entry in ipairs(M.active_entries()) do
    local matches_lsp = entry.lsp == true
      or (type(entry.lsp) == "string" and client and client.name == entry.lsp)
    if matches_lsp and not entry.info_only and entry.rhs ~= nil then
      local map_opts = vim.tbl_extend("force", {
        buffer = bufnr,
        silent = true,
        desc = "LSP: " .. entry.desc,
      }, entry.opts or {})
      vim.keymap.set(entry.mode, entry.lhs, entry.rhs, map_opts)
    end
  end
end

return M
