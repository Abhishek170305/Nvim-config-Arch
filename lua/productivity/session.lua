--- Project session management using mini.sessions (with safe native fallback).
--- Never auto-restores unwanted/broken sessions on startup (`autoread = false`).
--- Uses sessionoptions to avoid persisting terminal buffers; never deletes live buffers.
--- Initialize through `require("productivity").setup()`; direct use: `require("productivity.session").setup()`.

local M = {}

M.config = {
    directory = vim.fn.stdpath("data") .. "/sessions",
    local_file = "Session.vim",
    autowrite = true,
    root_markers = { ".git", "compile_commands.json", "pom.xml", "build.gradle", "pyproject.toml", "Cargo.toml", "go.mod" },
    keymaps = true,
}

local state = {
    initialized = false,
}

--- Derive a collision-free session filename for the current project root.
---@return string
function M.project_session_name()
    local bufname = vim.api.nvim_buf_get_name(0)
    local start_path = bufname ~= "" and bufname or vim.fn.getcwd()
    local root = vim.fs.root(start_path, M.config.root_markers) or vim.fn.getcwd()
    local base = vim.fn.fnamemodify(root, ":t"):gsub("[^%w%-_]", "_")
    if base == "" then
        base = "root"
    end
    local hash = vim.fn.sha256(root):sub(1, 8)
    return string.format("%s__%s.vim", base, hash)
end

--- Load mini.sessions if installed.
---@return table|nil MiniSessions
local function get_mini_sessions()
    local ok, sessions = pcall(require, "mini.sessions")
    if not ok then
        return nil
    end
    if not _G.MiniSessions then
        vim.fn.mkdir(M.config.directory, "p")
        sessions.setup({
            autoread = false,
            autowrite = M.config.autowrite,
            directory = M.config.directory,
            file = M.config.local_file,
            force = { read = false, write = true, delete = false },
        })
    end
    return sessions
end

--- Save a named or project-scoped session.
---@param name string|nil
function M.save(name)
    vim.fn.mkdir(M.config.directory, "p")
    local target = (name and name ~= "") and name or M.project_session_name()
    local ms = get_mini_sessions()
    if ms then
        local ok, err = pcall(ms.write, target, { force = true })
        if not ok then
            vim.notify("productivity.session: failed to save session: " .. tostring(err), vim.log.levels.ERROR)
        end
        return
    end

    local path = M.config.directory .. "/" .. target
    local ok, err = pcall(vim.cmd, "mksession! " .. vim.fn.fnameescape(path))
    if not ok then
        vim.notify("productivity.session: mksession failed: " .. tostring(err), vim.log.levels.ERROR)
        return
    end
    vim.notify("Saved session: " .. path, vim.log.levels.INFO)
end

--- Save a local `Session.vim` in current working directory.
function M.save_local()
    local ms = get_mini_sessions()
    if ms then
        local ok, err = pcall(ms.write, M.config.local_file, { force = true })
        if not ok then
            vim.notify("productivity.session: failed to write local session: " .. tostring(err), vim.log.levels.ERROR)
        end
        return
    end
    vim.cmd("mksession! " .. vim.fn.fnameescape(vim.fn.getcwd() .. "/" .. M.config.local_file))
end

--- Restore a named or project-scoped session.
---@param name string|nil
function M.load(name)
    local target = (name and name ~= "") and name or M.project_session_name()
    local ms = get_mini_sessions()
    if ms then
        if not ms.detected[target] then
            vim.notify("No saved session for project (" .. target .. ")", vim.log.levels.WARN)
            return
        end
        local ok, err = pcall(ms.read, target)
        if not ok then
            vim.notify("productivity.session: cannot restore session: " .. tostring(err), vim.log.levels.ERROR)
        end
        return
    end

    local path = M.config.directory .. "/" .. target
    if vim.fn.filereadable(path) ~= 1 then
        vim.notify("Session file not found: " .. path, vim.log.levels.WARN)
        return
    end
    -- Do not wipe the user's current buffers before restoring a session.
    vim.cmd("source " .. vim.fn.fnameescape(path))
end

--- Pick and restore a session interactively.
function M.pick()
    local ms = get_mini_sessions()
    if ms then
        if vim.tbl_count(ms.detected) == 0 then
            vim.notify("No saved sessions found in " .. M.config.directory, vim.log.levels.INFO)
            return
        end
        return ms.select()
    end

    local files = vim.fn.globpath(M.config.directory, "*.vim", false, true)
    if #files == 0 then
        vim.notify("No saved sessions found in " .. M.config.directory, vim.log.levels.INFO)
        return
    end
    vim.ui.select(files, {
        prompt = "Restore session:",
        format_item = function(item)
            return vim.fn.fnamemodify(item, ":t")
        end,
    }, function(choice)
        if choice then
            vim.cmd("source " .. vim.fn.fnameescape(choice))
        end
    end)
end

--- Delete a named or project-scoped session.
---@param name string|nil
function M.delete(name)
    local target = (name and name ~= "") and name or M.project_session_name()
    local ms = get_mini_sessions()
    if ms then
        if not ms.detected[target] then
            vim.notify("No saved session named: " .. target, vim.log.levels.WARN)
            return
        end
        local ok, err = pcall(ms.delete, target)
        if not ok then
            vim.notify("productivity.session: failed to delete session: " .. tostring(err), vim.log.levels.ERROR)
        end
        return
    end

    local path = M.config.directory .. "/" .. target
    if vim.fn.filereadable(path) == 1 then
        vim.fn.delete(path)
        vim.notify("Deleted session: " .. path, vim.log.levels.INFO)
    end
end

local function create_commands()
    vim.api.nvim_create_user_command("SessionSave", function(opts)
        M.save(opts.args)
    end, { nargs = "?", desc = "Save project session (or named session)" })

    vim.api.nvim_create_user_command("SessionLoad", function(opts)
        M.load(opts.args)
    end, { nargs = "?", desc = "Restore project session (or named session)" })

    vim.api.nvim_create_user_command("SessionPick", M.pick, { desc = "Pick and restore a saved session" })

    vim.api.nvim_create_user_command("SessionDelete", function(opts)
        M.delete(opts.args)
    end, { nargs = "?", desc = "Delete project session (or named session)" })

    vim.api.nvim_create_user_command("SessionWriteLocal", M.save_local, { desc = "Save local Session.vim in cwd" })
end

local function create_keymaps()
    -- Uses uppercase <leader>S prefix to avoid conflict with existing <leader>s (word replace).
    vim.keymap.set("n", "<leader>Ss", function()
        M.save()
    end, { desc = "Save project session" })
    vim.keymap.set("n", "<leader>Sl", function()
        M.load()
    end, { desc = "Load project session" })
    vim.keymap.set("n", "<leader>Sp", M.pick, { desc = "Pick and load session" })
    vim.keymap.set("n", "<leader>Sd", function()
        M.delete()
    end, { desc = "Delete project session" })
    vim.keymap.set("n", "<leader>Sw", M.save_local, { desc = "Save local Session.vim in cwd" })
end

--- Setup session management module.
---@param opts table|nil
function M.setup(opts)
    M.config = vim.tbl_deep_extend("force", M.config, opts or {})
    if state.initialized then
        return M
    end

    -- Keep buffers, splits, cwd, folds, and local options; exclude terminal buffers.
    vim.opt.sessionoptions = {
        "blank",
        "buffers",
        "curdir",
        "folds",
        "help",
        "tabpages",
        "winsize",
        "winpos",
        "localoptions",
    }

    get_mini_sessions()
    create_commands()
    if M.config.keymaps then
        create_keymaps()
    end
    state.initialized = true
end

return M
