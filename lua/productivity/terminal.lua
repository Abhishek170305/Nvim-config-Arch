--- Built-in terminal management: horizontal/vertical splits, project root,
--- multiple terminal buffers, terminal picker, and safe buffer closing.
--- Initialize through `require("productivity").setup()`; direct use: `require("productivity.terminal").setup()`.

local M = {}

M.config = {
    split_height = 15,
    split_width = 70,
    shell = nil, -- defaults to vim.o.shell
    root_markers = {
        ".git",
        "compile_commands.json",
        "CMakeLists.txt",
        "pom.xml",
        "build.gradle",
        "build.gradle.kts",
        "pyproject.toml",
        "Cargo.toml",
        "go.mod",
        "package.json",
    },
    keymaps = true,
}

local state = {
    initialized = false,
    last_term_buf = nil,
    seq = 0,
}

--- Detect project root for the current buffer, falling back to cwd.
---@return string
local function get_project_root()
    local bufname = vim.api.nvim_buf_get_name(0)
    local start_path = bufname ~= "" and bufname or vim.fn.getcwd()
    return vim.fs.root(start_path, M.config.root_markers) or vim.fn.getcwd()
end

--- Return list of valid terminal buffer numbers.
---@return integer[]
function M.list_terminals()
    local bufs = {}
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        if vim.api.nvim_buf_is_valid(buf) and vim.bo[buf].buftype == "terminal" then
            table.insert(bufs, buf)
        end
    end
    return bufs
end

--- Check whether a terminal buffer's underlying job is still running.
---@param bufnr integer
---@return boolean
function M.is_running(bufnr)
    if not vim.api.nvim_buf_is_valid(bufnr) then
        return false
    end
    local chan = vim.bo[bufnr].channel
    if not chan or chan <= 0 then
        return false
    end
    local status = vim.fn.jobwait({ chan }, 0)[1]
    return status == -1
end

--- Focus an existing window displaying `bufnr` if visible, or display it in a split.
---@param bufnr integer
---@param layout "horizontal"|"vertical"|"current"|nil
local function show_terminal_buf(bufnr, layout)
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
        if vim.api.nvim_win_get_buf(win) == bufnr then
            vim.api.nvim_set_current_win(win)
            state.last_term_buf = bufnr
            if M.is_running(bufnr) then
                vim.cmd("startinsert")
            end
            return
        end
    end

    if layout == "vertical" then
        vim.cmd("vsplit")
        vim.api.nvim_win_set_width(0, M.config.split_width)
    elseif layout == "horizontal" then
        vim.cmd("split")
        vim.api.nvim_win_set_height(0, M.config.split_height)
    end
    vim.api.nvim_win_set_buf(0, bufnr)
    state.last_term_buf = bufnr
    if M.is_running(bufnr) then
        vim.cmd("startinsert")
    end
end

--- Open a new built-in terminal buffer.
---@param opts table|nil { layout?: "horizontal"|"vertical"|"current", cwd?: string, cmd?: string|string[], start_insert?: boolean }
---@return integer bufnr
function M.open(opts)
    opts = opts or {}
    local layout = opts.layout or "horizontal"
    local cwd = opts.cwd or vim.fn.getcwd()

    if layout == "vertical" then
        vim.cmd("vsplit")
        vim.api.nvim_win_set_width(0, M.config.split_width)
    elseif layout == "horizontal" then
        vim.cmd("split")
        vim.api.nvim_win_set_height(0, M.config.split_height)
    end

    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_win_set_buf(0, buf)

    local cmd = opts.cmd or M.config.shell or vim.o.shell
    local job_id = vim.fn.jobstart(cmd, {
        term = true,
        cwd = cwd,
    })

    if job_id <= 0 then
        vim.notify("productivity.terminal: failed to start terminal job", vim.log.levels.ERROR)
        pcall(vim.api.nvim_buf_delete, buf, { force = true })
        return -1
    end

    state.seq = state.seq + 1
    vim.b[buf].productivity_term_id = state.seq
    vim.b[buf].productivity_term_cwd = cwd
    vim.bo[buf].bufhidden = "hide"
    state.last_term_buf = buf

    if opts.start_insert ~= false then
        vim.cmd("startinsert")
    end

    return buf
end

--- Open a terminal in a horizontal split (at project root by default).
function M.open_horizontal()
    return M.open({ layout = "horizontal", cwd = get_project_root() })
end

--- Open a terminal in a vertical split (at project root by default).
function M.open_vertical()
    return M.open({ layout = "vertical", cwd = get_project_root() })
end

--- Open a terminal in the detected project root.
function M.open_root()
    local root = get_project_root()
    return M.open({ layout = "horizontal", cwd = root })
end

--- Toggle or jump between editor and the last active terminal buffer.
function M.toggle()
    local cur_buf = vim.api.nvim_get_current_buf()
    if vim.bo[cur_buf].buftype == "terminal" then
        state.last_term_buf = cur_buf
        if #vim.api.nvim_tabpage_list_wins(0) > 1 then
            vim.cmd("hide")
        else
            vim.cmd("bprevious")
        end
        return
    end

    if state.last_term_buf and vim.api.nvim_buf_is_valid(state.last_term_buf) then
        show_terminal_buf(state.last_term_buf, "horizontal")
        return
    end

    local terms = M.list_terminals()
    if #terms > 0 then
        show_terminal_buf(terms[#terms], "horizontal")
        return
    end

    M.open_root()
end

--- Format a readable label for a terminal buffer.
---@param bufnr integer
---@return string
local function format_term_label(bufnr)
    local id = vim.b[bufnr].productivity_term_id or bufnr
    local cwd = vim.b[bufnr].productivity_term_cwd or ""
    local short_cwd = cwd ~= "" and vim.fn.fnamemodify(cwd, ":~") or ""
    local title = vim.b[bufnr].term_title or vim.api.nvim_buf_get_name(bufnr)
    local status = M.is_running(bufnr) and "running" or "exited"
    return string.format("[%d] (%s) %s %s", id, status, short_cwd, title)
end

--- Pick among open terminal buffers using mini.pick if available, else vim.ui.select.
function M.pick()
    local terms = M.list_terminals()
    if #terms == 0 then
        vim.notify("productivity.terminal: no open terminal buffers", vim.log.levels.INFO)
        return
    end

    local items = {}
    local by_label = {}
    for _, buf in ipairs(terms) do
        local label = format_term_label(buf)
        table.insert(items, label)
        by_label[label] = buf
    end

    local ok, pick = pcall(require, "mini.pick")
    if ok then
        if not _G.MiniPick then
            pick.setup()
        end
        return pick.start({
            source = {
                name = "Terminals",
                items = items,
                choose = function(item)
                    if not item or not by_label[item] then
                        return
                    end
                    vim.schedule(function()
                        show_terminal_buf(by_label[item], "horizontal")
                    end)
                end,
            },
        })
    end

    vim.ui.select(items, { prompt = "Select terminal:" }, function(choice)
        if choice and by_label[choice] then
            show_terminal_buf(by_label[choice], "horizontal")
        end
    end)
end

--- Safely close a terminal buffer (asks confirmation if process is still running unless `force` is true).
---@param bufnr integer|nil
---@param force boolean|nil
function M.close(bufnr, force)
    bufnr = bufnr or vim.api.nvim_get_current_buf()
    if not vim.api.nvim_buf_is_valid(bufnr) then
        return
    end
    if vim.bo[bufnr].buftype ~= "terminal" then
        if state.last_term_buf and vim.api.nvim_buf_is_valid(state.last_term_buf) then
            bufnr = state.last_term_buf
        else
            vim.notify("productivity.terminal: current buffer is not a terminal", vim.log.levels.WARN)
            return
        end
    end

    local do_delete = function()
        local ok, err = pcall(vim.api.nvim_buf_delete, bufnr, { force = true })
        if not ok then
            vim.notify("productivity.terminal: failed to close terminal: " .. tostring(err), vim.log.levels.ERROR)
            return
        end
        if state.last_term_buf == bufnr then
            state.last_term_buf = nil
        end
    end

    if not force and M.is_running(bufnr) then
        local choice = vim.fn.confirm("Terminal process is still running. Close it?", "&Yes\n&No", 2)
        if choice ~= 1 then
            return
        end
    end

    do_delete()
end

local function create_autocmds()
    local group = vim.api.nvim_create_augroup("ProductivityTerminal", { clear = true })
    vim.api.nvim_create_autocmd("TermOpen", {
        group = group,
        callback = function(ev)
            -- Clean UI inside terminal windows without overriding normal-mode exit behavior.
            local wins = vim.fn.win_findbuf(ev.buf)
            for _, win in ipairs(wins) do
                vim.wo[win].number = false
                vim.wo[win].relativenumber = false
                vim.wo[win].signcolumn = "no"
            end
            vim.bo[ev.buf].bufhidden = "hide"
            state.last_term_buf = ev.buf
        end,
        desc = "Configure terminal buffer options",
    })
end

local function create_commands()
    vim.api.nvim_create_user_command("TermH", M.open_horizontal, { desc = "Open terminal in horizontal split" })
    vim.api.nvim_create_user_command("TermV", M.open_vertical, { desc = "Open terminal in vertical split" })
    vim.api.nvim_create_user_command("TermRoot", M.open_root, { desc = "Open terminal at project root" })
    vim.api.nvim_create_user_command("TermPick", M.pick, { desc = "Pick among open terminal buffers" })
    vim.api.nvim_create_user_command("TermToggle", M.toggle, { desc = "Toggle terminal window" })
    vim.api.nvim_create_user_command("TermClose", function(opts)
        M.close(nil, opts.bang)
    end, { bang = true, desc = "Safely close terminal buffer (! forces)" })
end

local function create_keymaps()
    vim.keymap.set("n", "<leader>th", M.open_horizontal, { desc = "Terminal horizontal split" })
    vim.keymap.set("n", "<leader>tv", M.open_vertical, { desc = "Terminal vertical split" })
    vim.keymap.set("n", "<leader>tr", M.open_root, { desc = "Terminal in project root" })
    vim.keymap.set("n", "<leader>tp", M.pick, { desc = "Pick open terminal" })
    vim.keymap.set("n", "<leader>tt", M.toggle, { desc = "Toggle terminal" })
    vim.keymap.set("n", "<leader>tx", function()
        M.close(nil, false)
    end, { desc = "Close terminal safely" })

    -- Preserve bash/readline <C-w> and <C-l> in terminal mode; provide double-<C-\> and Alt-hjkl navigation.
    vim.keymap.set("t", "<C-\\><C-\\>", [[<C-\><C-n>]], { desc = "Exit terminal mode to Normal mode" })
    vim.keymap.set("t", "<A-h>", [[<C-\><C-n><C-w>h]], { desc = "Move to left window from terminal" })
    vim.keymap.set("t", "<A-j>", [[<C-\><C-n><C-w>j]], { desc = "Move to lower window from terminal" })
    vim.keymap.set("t", "<A-k>", [[<C-\><C-n><C-w>k]], { desc = "Move to upper window from terminal" })
    vim.keymap.set("t", "<A-l>", [[<C-\><C-n><C-w>l]], { desc = "Move to right window from terminal" })
end

--- Setup terminal module.
---@param opts table|nil
function M.setup(opts)
    M.config = vim.tbl_deep_extend("force", M.config, opts or {})
    if state.initialized then
        return M
    end
    create_autocmds()
    create_commands()
    if M.config.keymaps then
        create_keymaps()
    end
    state.initialized = true
end

return M
