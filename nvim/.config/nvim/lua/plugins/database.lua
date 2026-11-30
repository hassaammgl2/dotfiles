-- SQLite/Postgres/MySQL browser: vim-dadbod-ui ------------------------------
--
-- `vim-dadbod-ui` needs the CLI for the database you open: sqlite3 for
-- `*.db`/`*.sqlite` files (installed), psql/mysql for the others.
--
-- Usage:
--   :DBUI            open the sidebar (databases -> tables -> columns)
--   <leader>dd       toggle it
--   <leader>df       open the query buffer for the database under the cursor
-- Inside the sidebar: `A` add a connection, `<CR>` open a table, `<Tab>` jump
-- between the UI, the query buffer and the results. Query buffers are `sql`
-- filetype; run them with `:DB` (whole file) or `<leader>S` on a selection
-- once vim-dadbod-completion is added.
--
-- To browse a file: `:DBUIAddConnection` -> `sqlite:/absolute/path/db.sqlite`
-- or `:e db.sqlite` then `:DBUI`, or from the sidebar just `A` and paste the
-- path. Results come back as an editable grid; `:DBUIFindBuffer` reopens the
-- last query for that database.
return {
  {
    "kristijanhusak/vim-dadbod-ui",
    dependencies = { "tpope/vim-dadbod" },
    keys = {
      { "<leader>dd", "<cmd>DBUIToggle<CR>", desc = "Database browser" },
      { "<leader>df", "<cmd>DBUIFindBuffer<CR>", desc = "Database query buffer" },
    },
    config = function()
      -- Nerd font icons in the tree; the config sets up devicons for files.
      vim.g.db_ui_use_nerd_fonts = 1
      vim.g.db_ui_show_database_icon = 1
      -- `A` inserts a ready-to-edit connection skeleton per adapter.
      vim.g.db_ui_auto_execute_table_helpers = 1
      -- Keep query buffers between sessions instead of a temp dir.
      vim.g.db_ui_save_location = vim.fs.joinpath(vim.fn.stdpath("data"), "db_ui")
      -- Table helpers (`<leader>S` on a table) are faster without a confirm.
      vim.g.db_ui_use_nvim_notify = 1
    end,
  },
}
