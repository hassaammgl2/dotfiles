-- opencode.nvim: chat with the `opencode` agent without leaving Neovim ------
--
-- Needs the `opencode` CLI on PATH and a connected provider (run `opencode`
-- and `/connect` once). The plugin talks to the OpenCode server (V1 and V2
-- both work) and auto-starts the background service when it is not running.
--
-- Keys (all under <leader>o):
--   <leader>o   toggle the panel (open/close)
--   <leader>oi  open the prompt input (type, <Esc> then <CR> to send)
--   <leader>od  review the agent's diff, <leader>oc closes it
--   <leader>os  pick a session, <leader>oh prompt history
--   <leader>oo  jump to the output window, <leader>oz zoom
--   in visual mode <leader>oy adds the selection to the context
--
-- <leader>o is also the prefix of the other mappings, so a bare <leader>o
-- waits `timeoutlen` (300ms, see lua/config/options.lua) before toggling.
-- Lower that option if the delay feels long.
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
      keymap_prefix = "<leader>o",
      ui = {
        position = "right",
        input_position = "bottom",
        window_width = 0.4,
      },
    },
  },
}
