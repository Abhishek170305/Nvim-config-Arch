--- Git productivity built on installed mini.diff, mini.extra, and vim-fugitive.
--- Preserves existing <leader>gg and <leader>gd mappings.
--- Does not install gitsigns.nvim unless explicitly approved.
--- Initialize through `require("productivity").setup()`; direct use: `require("productivity.git").setup()`.

local M = {}

M.config = {
    keymaps = true,
}

local state = {
    initialized = false,
}

--- Get mini.diff safely, calling setup() only if not already configured.
---@return table|nil MiniDiff
local function get_diff()
    local ok, diff = pcall(require, "mini.diff")
    if not ok then
        vim.notify("productivity.git: mini.diff not available: " .. tostring(diff), vim.log.levels.ERROR)
        return nil
    end
    if not _G.MiniDiff then
        diff.setup({ source = diff.gen_source.git() })
    end
    return diff
end

--- Get mini.extra safely.
---@return table|nil MiniExtra
local function get_extra()
    local ok, extra = pcall(require, "mini.extra")
    if not ok then
        vim.notify("productivity.git: mini.extra not available: " .. tostring(extra), vim.log.levels.ERROR)
        return nil
    end
    if not _G.MiniExtra then
        extra.setup()
    end
    return extra
end

--- Resolve line range for normal mode (cursor line) or visual mode (selection).
---@return integer line_start, integer line_end
local function get_action_range()
    local mode = vim.fn.mode()
    if mode == "v" or mode == "V" or mode == "\22" then
        vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Esc>", true, false, true), "nx", false)
        local s = vim.fn.line("'<")
        local e = vim.fn.line("'>")
        if s > e then
            s, e = e, s
        end
        return s, e
    end
    local line = vim.fn.line(".")
    return line, line
end

--- Toggle inline hunk preview overlay in the current buffer.
function M.preview_hunk()
    local diff = get_diff()
    if not diff then
        return
    end
    local ok, err = pcall(diff.toggle_overlay, 0)
    if not ok then
        vim.notify("productivity.git: hunk preview unavailable (" .. tostring(err) .. ")", vim.log.levels.WARN)
    end
end

--- Stage hunk(s) covering cursor or visual selection.
function M.stage_hunk()
    local diff = get_diff()
    if not diff then
        return
    end
    local s, e = get_action_range()
    local ok, err = pcall(diff.do_hunks, 0, "apply", { line_start = s, line_end = e })
    if not ok then
        vim.notify("productivity.git: cannot stage hunk (" .. tostring(err) .. ")", vim.log.levels.WARN)
    end
end

--- Reset hunk(s) covering cursor or visual selection.
function M.reset_hunk()
    local diff = get_diff()
    if not diff then
        return
    end
    local s, e = get_action_range()
    local ok, err = pcall(diff.do_hunks, 0, "reset", { line_start = s, line_end = e })
    if not ok then
        vim.notify("productivity.git: cannot reset hunk (" .. tostring(err) .. ")", vim.log.levels.WARN)
    end
end

--- Export all Git hunks in open tracked buffers to the quickfix list.
function M.hunks_to_qf()
    local diff = get_diff()
    if not diff then
        return
    end
    local ok, qf = pcall(diff.export, "qf", { scope = "all" })
    if not ok or not qf or #qf == 0 then
        vim.notify("productivity.git: no hunks to export", vim.log.levels.INFO)
        return
    end
    vim.fn.setqflist(qf, "r")
    vim.cmd("botright copen")
end

--- Open MiniExtra git picker (`git_hunks`, `git_commits`, `git_branches`).
---@param picker_name string
function M.pick(picker_name)
    local extra = get_extra()
    if not extra or not extra.pickers[picker_name] then
        return
    end
    local ok, err = pcall(extra.pickers[picker_name])
    if not ok then
        vim.notify("productivity.git: " .. picker_name .. " unavailable (" .. tostring(err) .. ")", vim.log.levels.WARN)
    end
end

--- Show Git blame for current line (fast CLI lookup) or open Fugitive blame if requested.
function M.blame_line()
    local path = vim.api.nvim_buf_get_name(0)
    if path == "" then
        vim.notify("productivity.git: buffer has no file path", vim.log.levels.WARN)
        return
    end
    if vim.fn.executable("git") ~= 1 then
        vim.notify("productivity.git: 'git' executable not found", vim.log.levels.ERROR)
        return
    end
    local line = vim.fn.line(".")
    local dir = vim.fs.dirname(path)
    local res = vim.system({
        "git",
        "-C",
        dir,
        "blame",
        "-L",
        string.format("%d,%d", line, line),
        "--porcelain",
        path,
    }, { text = true }):wait(2000)

    if not res or res.code ~= 0 then
        vim.notify("productivity.git: git blame failed (" .. vim.trim(res and res.stderr or "") .. ")", vim.log.levels.WARN)
        return
    end

    local author = res.stdout:match("author ([^\n]+)") or "unknown"
    local summary = res.stdout:match("summary ([^\n]+)") or ""
    local sha = res.stdout:match("^(%x+)") or ""
    local ts = tonumber(res.stdout:match("author%-time (%d+)"))
    local date = ts and os.date("%Y-%m-%d", ts) or ""
    vim.notify(string.format("%s | %s (%s): %s", sha:sub(1, 8), author, date, summary), vim.log.levels.INFO)
end

local function create_commands()
    vim.api.nvim_create_user_command("GitHunkPreview", M.preview_hunk, { desc = "Toggle inline Git hunk preview" })
    vim.api.nvim_create_user_command("GitHunkStage", M.stage_hunk, { desc = "Stage Git hunk at cursor" })
    vim.api.nvim_create_user_command("GitHunkReset", M.reset_hunk, { desc = "Reset Git hunk at cursor" })
    vim.api.nvim_create_user_command("GitHunksQf", M.hunks_to_qf, { desc = "Send Git hunks to quickfix" })
    vim.api.nvim_create_user_command("GitBlameLine", M.blame_line, { desc = "Show Git blame for current line" })
end

local function create_keymaps()
    -- Preserves <leader>gg and <leader>gd from lua/pack.lua and [h/]h/[H/]H/gh/gH from mini.diff.
    vim.keymap.set("n", "<leader>gp", M.preview_hunk, { desc = "Preview Git hunk overlay" })
    vim.keymap.set({ "n", "x" }, "<leader>gs", M.stage_hunk, { desc = "Stage Git hunk/selection" })
    vim.keymap.set({ "n", "x" }, "<leader>gr", M.reset_hunk, { desc = "Reset Git hunk/selection" })
    vim.keymap.set("n", "<leader>gq", M.hunks_to_qf, { desc = "Send Git hunks to quickfix" })
    vim.keymap.set("n", "<leader>gh", function()
        M.pick("git_hunks")
    end, { desc = "Pick Git hunks" })
    vim.keymap.set("n", "<leader>gc", function()
        M.pick("git_commits")
    end, { desc = "Pick Git commits" })
    vim.keymap.set("n", "<leader>gb", function()
        M.pick("git_branches")
    end, { desc = "Pick Git branches" })
    vim.keymap.set("n", "<leader>gB", M.blame_line, { desc = "Show Git blame for current line" })
end

--- Setup git productivity module.
---@param opts table|nil
function M.setup(opts)
    M.config = vim.tbl_deep_extend("force", M.config, opts or {})
    if state.initialized then
        return M
    end
    create_commands()
    if M.config.keymaps then
        create_keymaps()
    end
    state.initialized = true
end

return M
