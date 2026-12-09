--- Quickfix and location-list management.
--- Note: Neovim 0.12 already provides [q / ]q / [Q / ]Q and [l / ]l / [L / ]L natively.
--- Initialize through `require("productivity").setup()`; direct use: `require("productivity.quickfix").setup()`.

local M = {}

M.config = {
    qf_height = 10,
    keymaps = true,
}

local state = {
    initialized = false,
}

--- Check whether a quickfix window is currently open in the current tabpage.
---@return boolean
local function is_qf_open()
    for _, info in ipairs(vim.fn.getwininfo()) do
        if info.quickfix == 1 and info.loclist == 0 and info.tabnr == vim.fn.tabpagenr() then
            return true
        end
    end
    return false
end

--- Check whether a location-list window is open for the current window.
---@return boolean
local function is_loc_open()
    local current = vim.api.nvim_get_current_win()
    local current_info = vim.fn.getwininfo(current)[1]
    if current_info and current_info.loclist == 1 then
        return true
    end
    local info = vim.fn.getloclist(current, { winid = 0 })
    return info.winid ~= nil and info.winid ~= 0 and vim.api.nvim_win_is_valid(info.winid)
end

--- Open the quickfix window if items exist.
function M.open_qf()
    if #vim.fn.getqflist() == 0 then
        vim.notify("Quickfix list is empty", vim.log.levels.INFO)
        return
    end
    vim.cmd("botright copen " .. tostring(M.config.qf_height))
end

--- Close the quickfix window.
function M.close_qf()
    vim.cmd("cclose")
end

--- Toggle the quickfix window.
function M.toggle_qf()
    if is_qf_open() then
        M.close_qf()
    else
        M.open_qf()
    end
end

--- Clear all entries from the quickfix list and close it.
function M.clear_qf()
    vim.fn.setqflist({}, "r")
    vim.cmd("cclose")
    vim.notify("Quickfix list cleared", vim.log.levels.INFO)
end

--- Toggle the location list for the current window.
function M.toggle_loc()
    if is_loc_open() then
        vim.cmd("lclose")
        return
    end
    local ok = pcall(vim.cmd, "botright lopen " .. tostring(M.config.qf_height))
    if not ok then
        vim.notify("Location list is empty", vim.log.levels.INFO)
    end
end

--- Populate the quickfix list with workspace diagnostics and open it.
function M.diagnostics_to_qf()
    vim.diagnostic.setqflist({ open = true })
end

--- Remove an item from the quickfix list (current line in qf window, or current qf index).
function M.remove_qf_item()
    local items = vim.fn.getqflist()
    if #items == 0 then
        return
    end

    local idx
    if vim.bo.buftype == "quickfix" then
        idx = vim.fn.line(".")
    else
        idx = vim.fn.getqflist({ idx = 0 }).idx
    end
    if not idx or idx < 1 or idx > #items then
        return
    end

    table.remove(items, idx)
    vim.fn.setqflist(items, "r")
    if #items == 0 then
        vim.cmd("cclose")
        return
    end
    local next_idx = math.min(idx, #items)
    vim.fn.setqflist({}, "a", { idx = next_idx })
    if vim.bo.buftype == "quickfix" then
        vim.api.nvim_win_set_cursor(0, { next_idx, 0 })
    end
end

local function create_autocmds()
    local group = vim.api.nvim_create_augroup("ProductivityQuickfix", { clear = true })
    vim.api.nvim_create_autocmd("FileType", {
        group = group,
        pattern = "qf",
        callback = function(ev)
            vim.keymap.set("n", "dd", M.remove_qf_item, { buffer = ev.buf, desc = "Remove quickfix entry" })
            vim.keymap.set("n", "q", "<cmd>close<CR>", { buffer = ev.buf, silent = true, desc = "Close quickfix window" })
        end,
        desc = "Buffer-local quickfix helpers",
    })
end

local function create_commands()
    vim.api.nvim_create_user_command("QfToggle", M.toggle_qf, { desc = "Toggle quickfix window" })
    vim.api.nvim_create_user_command("QfClear", M.clear_qf, { desc = "Clear quickfix list" })
    vim.api.nvim_create_user_command("QfDiagnostics", M.diagnostics_to_qf, { desc = "Send diagnostics to quickfix" })
    vim.api.nvim_create_user_command("LocToggle", M.toggle_loc, { desc = "Toggle location list" })
end

local function create_keymaps()
    vim.keymap.set("n", "<leader>qo", M.open_qf, { desc = "Open quickfix window" })
    vim.keymap.set("n", "<leader>qc", M.close_qf, { desc = "Close quickfix window" })
    vim.keymap.set("n", "<leader>qt", M.toggle_qf, { desc = "Toggle quickfix window" })
    vim.keymap.set("n", "<leader>qx", M.clear_qf, { desc = "Clear quickfix list" })
    vim.keymap.set("n", "<leader>ql", M.toggle_loc, { desc = "Toggle location list" })
    vim.keymap.set("n", "<leader>qd", M.diagnostics_to_qf, { desc = "Send diagnostics to quickfix" })
    vim.keymap.set("n", "<leader>qr", M.remove_qf_item, { desc = "Remove current quickfix item" })
end

--- Setup quickfix module.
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
