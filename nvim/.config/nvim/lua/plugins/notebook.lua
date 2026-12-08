-- Jupyter notebooks: jupytext (open/save) + molten (run cells, inline plots) --
--
-- lua/config/notebook.lua provisions the pieces Neovim cannot install as
-- plugins: the `jupytext` CLI and a Python venv (pynvim, jupyter_client,
-- ipykernel, nbformat, ...) that nvim's python host and molten use.
--
-- Workflow:
--   1. open `notebook.ipynb` - jupytext.nvim shows it as `# %%` python; the
--      buffer is edited normally (treesitter, LSP, blink) and `:w` writes the
--      .ipynb back to disk.
--   2. `:MoltenInit` (or <leader>ni) - pick a kernel; the venv's ipykernel is
--      listed as "python3".
--   3. run code with <leader>nc (cell), <leader>nl (line), <leader>nv
--      (selection); output/plots appear below the cell.
--   4. `:MoltenExportOutput!` (<leader>nE) writes the outputs into the .ipynb;
--      `:MoltenImportOutput` (<leader>nI) pulls existing outputs back in.
--
-- Plots need ImageMagick for image.nvim (`sudo pacman -S imagemagick`). Kitty
-- is the recommended backend; WezTerm speaks the protocol but is slower, and
-- inside tmux it needs `set -g allow-passthrough on`.
local notebook = require("config.notebook")

-- nvim's python host (remote plugin API) and the kernels molten starts both
-- come from the venv created by :NotebookSetup.
vim.g.python3_host_prog = notebook.python

-- Molten >= 1.9 is configured through `vim.g` only (there is no Lua setup()).
vim.g.molten_image_provider = "image.nvim"
vim.g.molten_output_win_max_height = 20
-- Keep the output window closed until asked for; results are shown as virtual
-- text below the cell instead (`:MoltenShowOutput` / <leader>no for the rest).
vim.g.molten_auto_open_output = false
vim.g.molten_virt_text_output = true

return {
  {
    "GCBallesteros/jupytext.nvim",
    opts = {
      style = "percent",
      output_extension = "py",
    },
  },

  {
    "3rd/image.nvim",
    config = function()
      if vim.fn.executable("magick") == 0 then
        vim.notify(
          "image.nvim: ImageMagick is missing, plots will not render (`sudo pacman -S imagemagick`)",
          vim.log.levels.WARN
        )
        return
      end
      require("image").setup({
        backend = "kitty",
        processor = "magick_cli",
        integrations = {},
        max_width = 100,
        max_height = 12,
        -- Molten renders windows only as tall as the output needs; the
        -- percentage caps would crop images, so they are disabled.
        max_height_window_percentage = math.huge,
        max_width_window_percentage = math.huge,
        window_overlap_clear_enabled = true,
        window_overlap_clear_ft_ignore = { "cmp_menu", "cmp_docs", "" },
      })
    end,
  },

  {
    "benlubas/molten-nvim",
    version = "^1.0.0",
    keys = {
      { "<leader>ni", "<cmd>MoltenInit<CR>", desc = "Notebook: init kernel" },
      { "<leader>nc", "<cmd>MoltenReevaluateCell<CR>", desc = "Notebook: run cell" },
      { "<leader>nl", "<cmd>MoltenEvaluateLine<CR>", desc = "Notebook: run line" },
      { "<leader>nv", "<cmd>MoltenEvaluateVisual<CR>", mode = "v", desc = "Notebook: run selection" },
      { "<leader>no", "<cmd>MoltenShowOutput<CR>", desc = "Notebook: show output" },
      { "<leader>nh", "<cmd>MoltenHideOutput<CR>", desc = "Notebook: hide output" },
      { "<leader>ne", "<cmd>noautocmd MoltenEnterOutput<CR>", desc = "Notebook: enter output" },
      { "<leader>nd", "<cmd>MoltenDelete<CR>", desc = "Notebook: delete cell" },
      { "<leader>nx", "<cmd>MoltenInterrupt<CR>", desc = "Notebook: interrupt kernel" },
      { "<leader>np", "<cmd>MoltenImagePopup<CR>", desc = "Notebook: image popup" },
      { "<leader>nI", "<cmd>MoltenImportOutput<CR>", desc = "Notebook: import ipynb outputs" },
      { "<leader>nE", "<cmd>MoltenExportOutput!<CR>", desc = "Notebook: export outputs to ipynb" },
    },
    config = function()
      -- jupytext CLI + python venv + `:UpdateRemotePlugins` when needed.
      notebook.bootstrap()
    end,
  },
}
