-- opencode.nvim: chat with the `opencode` agent without leaving Neovim ------
--
-- Needs the `opencode` CLI on PATH and a connected provider (run `opencode`
-- and `/connect` once). The plugin talks to the OpenCode server (V1 and V2
-- both work) and auto-starts the background service when it is not running.
--
-- Keys:
--   <leader>o   toggle the panel (open/close)
--   <leader>ai  open the prompt input (type, <Esc> then <CR> to send)
--   <leader>ad  review the agent's diff, <leader>ac closes it
--   <leader>as  pick a session, <leader>ah prompt history
--   <leader>ao  jump to the output window, <leader>az zoom
--   in visual mode <leader>ay adds the selection to the context
--
-- The plugin's own mappings stay on their default `<leader>o` prefix but are
-- moved to `<leader>a` so that a single `<leader>o` press can toggle the panel
-- without waiting for `timeoutlen` on every other `<leader>o<key>` sequence.
--
-- fzf-lua (installed in lua/plugins/editor.lua) is reused as the picker.
-- Disable everything with `default_global_keymaps = false` and declare your own
-- keys under `keymap.editor`, see docs/configuration.md in the plugin repo.
return {
  {
    "sudo-tee/opencode.nvim",
    dependencies = {
      "ibhagwan/fzf-lua",
    },
    keys = {
      { "<leader>o", "<cmd>Opencode<CR>", desc = "Open opencode" },
    },
    opts = {
      preferred_picker = "fzf-lua",
      keymap_prefix = "<leader>a",
      ui = {
        position = "right",
        input_position = "bottom",
        window_width = 0.4,
      },
    },
  },
}
