-- Notebook support bootstrap (jupytext + molten). --------------------------
--
-- Neovim provisions both pieces itself on the first start that loads
-- lua/plugins/notebook.lua, so nothing has to be installed by hand:
--
--   * `jupytext` CLI (via `uv tool`) - converts .ipynb <-> `# %%` plain text,
--     used by jupytext.nvim when a notebook is opened.
--   * a Python venv in stdpath("data")/molten-venv - nvim's python host
--     (pynvim, jupyter_client) plus what molten needs for kernels and plots:
--       pynvim        remote plugin host, molten talks to nvim through it
--       jupyter_client start/stop kernels and stream their output
--       ipykernel     the Python kernel that actually runs the cells
--       nbformat      :MoltenImportOutput / :MoltenExportOutput (.ipynb)
--       cairosvg      transparent SVG plots -> png
--       pillow        :MoltenImagePopup
--       pyperclip     :MoltenYankOutput! to the system clipboard
--
-- The only thing Neovim cannot install for you is ImageMagick, which
-- image.nvim needs to size/convert plots (`sudo pacman -S imagemagick`).
-- Without it code still runs, only inline images are skipped.
--
-- `:NotebookSetup` re-runs the whole provisioning (also repairs a broken
-- venv). Set `vim.g.notebook_autosetup = 0` to disable the automatic run.
local M = {}

local data = vim.fn.stdpath("data")
local state = vim.fn.stdpath("state")

M.venv = vim.fs.joinpath(data, "molten-venv")
M.python = vim.fs.joinpath(M.venv, "bin", "python")
M.marker = vim.fs.joinpath(M.venv, ".deps-ok")

local packages = {
  "pynvim",
  "jupyter_client",
  "ipykernel",
  "nbformat",
  "cairosvg",
  "pillow",
  "pyperclip",
}

local function notify(msg, level)
  vim.schedule(function()
    vim.notify(msg, level)
  end)
end

---@param cmd string[]
---@param on_exit fun(out: vim.SystemCompleted)
local function run(cmd, on_exit)
  vim.system(cmd, { text = true }, function(out)
    vim.schedule(function()
      on_exit(out)
    end)
  end)
end

--- Is molten already registered as a remote plugin?
function M.manifest_has_molten()
  local manifest = vim.fs.joinpath(state, "rplugin.vim")
  if vim.fn.filereadable(manifest) == 0 then
    return false
  end
  for _, line in ipairs(vim.fn.readfile(manifest)) do
    if line:find("molten", 1, true) then
      return true
    end
  end
  return false
end

function M.update_remote_plugins()
  local ok, err = pcall(vim.cmd, "UpdateRemotePlugins")
  if not ok then
    notify("notebook: UpdateRemotePlugins failed: " .. tostring(err), vim.log.levels.WARN)
  end
end

function M.ensure_jupytext()
  if vim.fn.executable("jupytext") == 1 then
    return
  end
  if vim.fn.executable("uv") == 0 then
    notify("notebook: `uv` is missing - install it, then run :NotebookSetup", vim.log.levels.ERROR)
    return
  end
  notify("notebook: installing the jupytext CLI in the background...", vim.log.levels.INFO)
  run({ "uv", "tool", "install", "jupytext" }, function(out)
    if out.code == 0 then
      notify("notebook: jupytext ready (.ipynb opens as `# %%` python)", vim.log.levels.INFO)
    else
      notify("notebook: `uv tool install jupytext` failed\n" .. (out.stderr or out.stdout or ""), vim.log.levels.ERROR)
    end
  end)
end

--- @param on_done? fun(ok: boolean)
function M.ensure_venv(on_done)
  local done = on_done or function() end

  if vim.fn.filereadable(M.marker) == 1 and vim.fn.executable(M.python) == 1 then
    done(true)
    return
  end
  if vim.fn.executable("uv") == 0 then
    notify("notebook: `uv` is missing - install it, then run :NotebookSetup", vim.log.levels.ERROR)
    done(false)
    return
  end

  notify("notebook: provisioning the molten Python venv (first run only)...", vim.log.levels.INFO)

  local function install()
    local cmd = { "uv", "pip", "install", "--python", M.python }
    vim.list_extend(cmd, packages)
    run(cmd, function(out)
      if out.code ~= 0 then
        notify("notebook: `uv pip install` failed\n" .. (out.stderr or out.stdout or ""), vim.log.levels.ERROR)
        done(false)
        return
      end
      vim.fn.writefile({ os.date("%Y-%m-%d %H:%M:%S") }, M.marker)
      notify("notebook: Python venv ready", vim.log.levels.INFO)
      done(true)
    end)
  end

  if vim.fn.executable(M.python) == 1 then
    install()
    return
  end

  local venv_cmd = { "uv", "venv", M.venv }
  if vim.fn.executable("python3.13") == 1 then
    vim.list_extend(venv_cmd, { "--python", "3.13" })
  end
  run(venv_cmd, function(out)
    if out.code == 0 then
      install()
    else
      notify("notebook: `uv venv` failed\n" .. (out.stderr or out.stdout or ""), vim.log.levels.ERROR)
      done(false)
    end
  end)
end

--- Called from lua/plugins/notebook.lua on every start; cheap when ready.
function M.bootstrap()
  if vim.g.notebook_autosetup == 0 then
    return
  end
  M.ensure_jupytext()
  M.ensure_venv(function(ok)
    if ok and not M.manifest_has_molten() then
      M.update_remote_plugins()
      notify("notebook: molten ready - restart Neovim once, then :MoltenInit", vim.log.levels.INFO)
    end
  end)
end

function M.setup()
  vim.api.nvim_create_user_command("NotebookSetup", function()
    M.ensure_jupytext()
    M.ensure_venv(function(ok)
      if not ok then
        return
      end
      M.update_remote_plugins()
      notify("notebook: setup done - restart Neovim once, then :MoltenInit", vim.log.levels.INFO)
    end)
  end, { desc = "Provision jupytext + the molten Python venv" })
end

return M
