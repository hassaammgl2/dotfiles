-- opencode.nvim: chat with the `opencode` agent without leaving Neovim ------
--
-- Needs the `opencode` CLI on PATH and a connected provider (run `opencode`
-- and `/connect` once). The plugin talks to the OpenCode server (V1 and V2
-- both work) and auto-starts the background service when it is not running.
--
-- Everyday keys (defaults, all under `<leader>o`):
--   <leader>og  toggle the panel (open output + input)
--   <leader>oi  open the prompt input (insert mode, type, <Esc> then <CR>)
--   <leader>od  review the agent's diff, <leader>oc closes it
--   <leader>os  pick a session, <leader>oh prompt history
--   in visual mode: <leader>oy adds the selection to the context
--
-- fzf-lua (installed in lua/plugins/editor.lua) is reused as the picker.
-- Note: `<leader>o` alone still opens the explorer (editor.lua); the pair only
-- costs the usual `timeoutlen` wait.
--
-- Disable everything with `default_global_keymaps = false` and declare your own
-- keys under `keymap.editor`, see docs/configuration.md in the plugin repo.
return {
  {
    "sudo-tee/opencode.nvim",
    dependencies = {
      "ibhagwan/fzf-lua",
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
