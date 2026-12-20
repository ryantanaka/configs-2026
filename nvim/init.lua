-- ~/.config/nvim/init.lua
-- Minimal Neovim config for Java: your vimrc settings + file jumping,
-- autocomplete, and Java code intelligence. Requires Neovim 0.11+.
--
-- One-time setup:  brew install neovim jdtls ripgrep fd

-- Leader must be set before plugins load
vim.g.mapleader = " "

---------------------------------------------------------------------------
-- Options (ported from your vimrc)
---------------------------------------------------------------------------
local opt = vim.opt

-- Indentation
opt.expandtab = true
opt.tabstop = 4
opt.shiftwidth = 4
opt.softtabstop = 4

-- Line numbers
opt.number = true
opt.relativenumber = true

-- Search (incsearch and hlsearch are already on by default in Neovim)
opt.ignorecase = true
opt.smartcase = true

-- Usability
opt.scrolloff = 8
opt.sidescrolloff = 8
opt.wrap = false
opt.clipboard = "unnamedplus" -- system clipboard
opt.splitright = true -- vertical splits open on the right
opt.splitbelow = true -- horizontal splits open below

-- Appearance
opt.cursorline = true
opt.colorcolumn = "100"
opt.signcolumn = "yes" -- always show the gutter so errors don't shift the text
opt.showmatch = true

-- Files
opt.swapfile = false
opt.backup = false
opt.undofile = true -- Neovim keeps undo history in ~/.local/state/nvim/undo

---------------------------------------------------------------------------
-- Keymaps (ported from your vimrc)
---------------------------------------------------------------------------
local map = vim.keymap.set

map("n", "<leader>h", "<cmd>nohlsearch<CR>", { desc = "Clear search highlights" })
map("n", "<C-d>", "<C-d>zz")
map("n", "<C-u>", "<C-u>zz")
map("n", "n", "nzzzv")
map("n", "N", "Nzzzv")

-- Splits. Move with Ctrl+h/j/k/l. tmux only grabs Alt+arrows, Shift+arrows and
-- its Ctrl+a prefix, so none of these collide with it.
-- (Ctrl+l used to redraw the screen; :nohlsearch and <leader>h cover most of that.)
map("n", "<C-h>", "<C-w>h", { desc = "Go to left split" })
map("n", "<C-j>", "<C-w>j", { desc = "Go to lower split" })
map("n", "<C-k>", "<C-w>k", { desc = "Go to upper split" })
map("n", "<C-l>", "<C-w>l", { desc = "Go to right split" })

-- Resize in small steps (leader based, so tmux's Shift+arrows stay tmux's)
map("n", "<leader>,", "<cmd>vertical resize -5<CR>", { desc = "Narrower split" })
map("n", "<leader>.", "<cmd>vertical resize +5<CR>", { desc = "Wider split" })
map("n", "<leader>-", "<cmd>resize -3<CR>", { desc = "Shorter split" })
map("n", "<leader>+", "<cmd>resize +3<CR>", { desc = "Taller split" })
map("n", "<leader>=", "<C-w>=", { desc = "Equalize split sizes" })

---------------------------------------------------------------------------
-- Plugin manager (lazy.nvim installs itself on first launch)
---------------------------------------------------------------------------
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
  vim.fn.system({
    "git", "clone", "--filter=blob:none", "--branch=stable",
    "https://github.com/folke/lazy.nvim.git", lazypath,
  })
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
  -- Fuzzy finding: files, text, open buffers, classes/methods
  {
    "nvim-telescope/telescope.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
  },

  -- Autocomplete from the language server (no AI)
  {
    "saghen/blink.cmp",
    version = "1.*",
    opts = {
      keymap = { preset = "default" },
      signature = { enabled = true },
      completion = {
        menu = {
          draw = {
            columns = { { "label", "label_description", gap = 1 }, { "kind" } },
          },
        },
      },    
    },
  },

  -- Java language server glue (ships the "jdtls" LSP config)
  { "mfussenegger/nvim-jdtls" },

  -- Colour theme: Catppuccin Frappe (a shade lighter than tmux, so they contrast)
  {
    "catppuccin/nvim",
    name = "catppuccin",
    priority = 1000, -- load before everything else so colours apply first
    config = function()
      vim.cmd.colorscheme("catppuccin-frappe")
    end,
  },
})

---------------------------------------------------------------------------
-- Java language server
---------------------------------------------------------------------------
-- JDTLS needs a newer JDK than Java 21 to run. Homebrew's jdtls installs one,
-- so point the server at it. This does not affect the `java` you use in tmux.
local brew_jdk = "/opt/homebrew/opt/openjdk/libexec/openjdk.jdk/Contents/Home"
if vim.uv.fs_stat(brew_jdk) then
  vim.lsp.config("jdtls", { cmd_env = { JAVA_HOME = brew_jdk } })
end
vim.lsp.enable("jdtls")

-- Show errors and warnings inline, next to the code
vim.diagnostic.config({ virtual_text = true, severity_sort = true })

---------------------------------------------------------------------------
-- Navigation keymaps
---------------------------------------------------------------------------
local function telescope(picker)
  return function() require("telescope.builtin")[picker]() end
end

map("n", "<leader>ff", telescope("find_files"), { desc = "Find file" })
map("n", "<leader>fg", telescope("live_grep"), { desc = "Search text in project" })
map("n", "<leader>fb", telescope("buffers"), { desc = "Switch open file" })
map("n", "<leader>fs", telescope("lsp_dynamic_workspace_symbols"), { desc = "Find class/method" })
map("n", "<leader>fd", telescope("diagnostics"), { desc = "List errors" })

-- Only active in buffers where the language server is attached
vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(args)
    local o = { buffer = args.buf }
    map("n", "gd", vim.lsp.buf.definition, o) -- go to definition (<C-o> to come back)
    map("n", "<leader>e", vim.diagnostic.open_float, o) -- full error message under cursor
  end,
})

-- Built in, no mapping needed:
--   K     docs for the thing under the cursor
--   grr   find references          grn   rename
--   gra   code actions (add import, implement methods, generate constructor)
--   gO    outline of the current file
--   ]d    next error               [d    previous error
--   <C-^> flip to the previous file

-- run mvn
map("n", "<leader>r", function()
  vim.cmd("write")
  vim.fn.system({ "tmux", "send-keys", "-t", "{last}", "mvn -q compile exec:java", "Enter" })
end, { desc = "Run in other tmux pane" })
