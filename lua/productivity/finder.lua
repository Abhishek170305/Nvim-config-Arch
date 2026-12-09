--- Fuzzy finding and project navigation powered by mini.pick + mini.extra.
--- Initialize through `require("productivity").setup()`; direct use: `require("productivity.finder").setup()`.

local M = {}

M.config = {
    root_markers = {
        ".git",
        "compile_commands.json",
        "CMakeLists.txt",
        "Makefile",
        "pom.xml",
        "build.gradle",
        "build.gradle.kts",
        "settings.gradle",
        "settings.gradle.kts",
        "pyproject.toml",
        "setup.py",
        "Cargo.toml",
        "go.mod",
        "package.json",
        ".nvim.lua",
    },
    exclude_globs = {
        "!.git/**",
        "!build/**",
        "!cmake-build-*/**",
        "!node_modules/**",
        "!target/**",
        "!dist/**",
        "!out/**",
        "!__pycache__/**",
        "!.venv/**",
        "!venv/**",
        "!.gradle/**",
        "!.idea/**",
        "!.cache/**",
        "!*.o",
        "!*.obj",
        "!*.class",
        "!*.pyc",
        "!*.pyo",
        "!*.out",
    },
    keymaps = true,
}

local state = {
    initialized = false,
}

--- Load mini.pick (and ensure setup was called if needed).
---@return table|nil MiniPick
local function get_pick()
    local ok, pick = pcall(require, "mini.pick")
    if not ok then
        vim.notify("productivity.finder: mini.pick is not available: " .. tostring(pick), vim.log.levels.ERROR)
        return nil
    end
    if not _G.MiniPick then
        pick.setup()
    end
    return pick
end

--- Load mini.extra (and ensure setup was called if needed).
---@return table|nil MiniExtra
local function get_extra()
    local ok, extra = pcall(require, "mini.extra")
    if not ok then
        vim.notify("productivity.finder: mini.extra is not available: " .. tostring(extra), vim.log.levels.ERROR)
        return nil
    end
    if not _G.MiniExtra then
        extra.setup()
    end
    return extra
end

--- Detect the project root for a buffer, falling back to current working directory.
---@param bufnr integer|nil
---@return string
function M.project_root(bufnr)
    bufnr = bufnr or 0
    local bufname = vim.api.nvim_buf_get_name(bufnr)
    local start_path = bufname ~= "" and bufname or vim.fn.getcwd()
    local root = vim.fs.root(start_path, M.config.root_markers)
    if root and root ~= "" then
        return root
    end
    return vim.fn.getcwd()
end

--- Build a CLI command for finding files including hidden files while excluding build artifacts.
---@return string[]|nil
local function build_hidden_files_cmd()
    if vim.fn.executable("rg") == 1 then
        local cmd = { "rg", "--files", "--hidden", "--color=never" }
        for _, glob in ipairs(M.config.exclude_globs) do
            table.insert(cmd, "--glob")
            table.insert(cmd, glob)
        end
        return cmd
    end
    if vim.fn.executable("fd") == 1 then
        local cmd = { "fd", "--type", "f", "--hidden", "--color=never" }
        for _, glob in ipairs(M.config.exclude_globs) do
            local clean = glob:gsub("^!", ""):gsub("/%*%*$", "")
            table.insert(cmd, "--exclude")
            table.insert(cmd, clean)
        end
        return cmd
    end
    return nil
end

--- Find project files from the detected project root.
---@param opts table|nil
function M.files(opts)
    local pick = get_pick()
    if not pick then
        return
    end
    local root = M.project_root(0)
    local picker_opts = vim.tbl_deep_extend("force", {
        source = { cwd = root, name = "Project files" },
    }, opts or {})
    return pick.builtin.files(nil, picker_opts)
end

--- Find project files including hidden files (dotfiles) with build/dependency exclusions.
---@param opts table|nil
function M.files_hidden(opts)
    local pick = get_pick()
    if not pick then
        return
    end
    local root = M.project_root(0)
    local cmd = build_hidden_files_cmd()
    if not cmd then
        vim.notify(
            "productivity.finder: 'rg' or 'fd' not found; falling back to default files picker",
            vim.log.levels.WARN
        )
        return M.files(opts)
    end
    local picker_opts = vim.tbl_deep_extend("force", {
        source = { cwd = root, name = "Project files (hidden)" },
    }, opts or {})
    return pick.builtin.cli({ command = cmd }, picker_opts)
end

--- Live grep across project root (uses ripgrep if installed, else git grep).
---@param apply_excludes boolean|nil
function M.grep_live(apply_excludes)
    local pick = get_pick()
    if not pick then
        return
    end
    local has_rg = vim.fn.executable("rg") == 1
    local has_git = vim.fn.executable("git") == 1
    if not has_rg and not has_git then
        vim.notify("productivity.finder: live grep requires 'rg' (ripgrep) or 'git'", vim.log.levels.ERROR)
        return
    end

    local root = M.project_root(0)
    local globs = {}
    if has_rg and apply_excludes then
        -- Note: mini.pick passes each glob via `--glob <g>`; standard excludes keep noise out.
        globs = vim.deepcopy(M.config.exclude_globs)
    end

    local local_opts = {
        tool = has_rg and "rg" or "git",
        globs = globs,
    }
    local picker_opts = {
        source = {
            cwd = root,
            name = apply_excludes and "Grep live (filtered)" or "Grep live (project)",
        },
    }
    return pick.builtin.grep_live(local_opts, picker_opts)
end

--- Search word under cursor across the detected project root.
function M.grep_word()
    local pick = get_pick()
    if not pick then
        return
    end
    local word = vim.fn.expand("<cword>")
    if not word or word == "" then
        vim.notify("productivity.finder: no word under cursor", vim.log.levels.WARN)
        return
    end
    local root = M.project_root(0)
    return pick.builtin.grep(
        { pattern = word, method = "plain" },
        { source = { cwd = root, name = string.format("Grep word (%s)", word) } }
    )
end

--- Extract currently selected visual text safely (single-line) and search across project root.
function M.grep_visual()
    local pick = get_pick()
    if not pick then
        return
    end

    -- Exit visual mode cleanly so '< and '> marks are updated.
    local mode = vim.fn.mode()
    if mode == "v" or mode == "V" or mode == "\22" then
        vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Esc>", true, false, true), "nx", false)
    end

    local start_pos = vim.fn.getpos("'<")
    local end_pos = vim.fn.getpos("'>")
    local start_line, start_col = start_pos[2], start_pos[3]
    local end_line, end_col = end_pos[2], end_pos[3]

    if start_line == 0 or end_line == 0 then
        vim.notify("productivity.finder: no visual selection found", vim.log.levels.WARN)
        return
    end

    if start_line > end_line or (start_line == end_line and start_col > end_col) then
        start_line, end_line = end_line, start_line
        start_col, end_col = end_col, start_col
    end

    local lines = vim.api.nvim_buf_get_lines(0, start_line - 1, end_line, false)
    if #lines == 0 then
        return
    end
    if #lines > 1 then
        vim.notify("productivity.finder: multi-line selection trimmed to first line for grep", vim.log.levels.INFO)
    end

    local text = lines[1]
    if #lines == 1 then
        text = string.sub(text, start_col, end_col)
    else
        text = string.sub(text, start_col)
    end
    text = vim.trim(text)
    if text == "" then
        vim.notify("productivity.finder: selected text is empty", vim.log.levels.WARN)
        return
    end

    local root = M.project_root(0)
    return pick.builtin.grep(
        { pattern = text, method = "plain" },
        { source = { cwd = root, name = string.format("Grep selection (%s)", text) } }
    )
end

--- Pick from open buffers.
function M.buffers()
    local pick = get_pick()
    if not pick then
        return
    end
    return pick.builtin.buffers()
end

--- Pick from recent files (optionally restricted to current project root).
---@param current_project boolean|nil
function M.recent_files(current_project)
    local pick = get_pick()
    local extra = get_extra()
    if not pick or not extra then
        return
    end
    local opts = current_project and { source = { cwd = M.project_root(0), name = "Recent files (project)" } } or nil
    return extra.pickers.oldfiles({ current_dir = current_project == true, preserve_order = true }, opts)
end

--- Pick from Git files (tracked or modified) if inside a Git repository.
---@param scope string|nil "tracked"|"modified"|"untracked"
function M.git_files(scope)
    local extra = get_extra()
    if not extra then
        return
    end
    if vim.fn.executable("git") ~= 1 then
        vim.notify("productivity.finder: 'git' executable not found", vim.log.levels.ERROR)
        return
    end
    local ok, err = pcall(extra.pickers.git_files, { scope = scope or "tracked" })
    if not ok then
        vim.notify("productivity.finder: git_files unavailable (" .. tostring(err) .. ")", vim.log.levels.WARN)
    end
end

--- Pick lines in current buffer.
function M.buffer_lines()
    local extra = get_extra()
    if not extra then
        return
    end
    return extra.pickers.buf_lines({ scope = "current" })
end

--- Pick help tags.
function M.help()
    local pick = get_pick()
    if not pick then
        return
    end
    return pick.builtin.help()
end

--- Pick keymaps.
function M.keymaps()
    local extra = get_extra()
    if not extra then
        return
    end
    return extra.pickers.keymaps()
end

--- Pick diagnostics.
function M.diagnostics()
    local extra = get_extra()
    if not extra then
        return
    end
    return extra.pickers.diagnostic()
end

--- Resume the most recent picker.
function M.resume()
    local pick = get_pick()
    if not pick then
        return
    end
    return pick.builtin.resume()
end

local function create_commands()
    vim.api.nvim_create_user_command("FindFiles", function()
        M.files()
    end, { desc = "Find files in project root" })

    vim.api.nvim_create_user_command("FindHidden", function()
        M.files_hidden()
    end, { desc = "Find files including hidden (with exclusions)" })

    vim.api.nvim_create_user_command("FindGrep", function()
        M.grep_live(false)
    end, { desc = "Live grep across project root" })

    vim.api.nvim_create_user_command("FindWord", function()
        M.grep_word()
    end, { desc = "Grep word under cursor in project root" })

    vim.api.nvim_create_user_command("FindBuffers", function()
        M.buffers()
    end, { desc = "Pick open buffer" })

    vim.api.nvim_create_user_command("FindRecent", function(opts)
        M.recent_files(opts.bang)
    end, { bang = true, desc = "Pick recent files (! for current project only)" })

    vim.api.nvim_create_user_command("FindGitFiles", function(opts)
        M.git_files(opts.args ~= "" and opts.args or "tracked")
    end, { nargs = "?", desc = "Pick Git files (tracked|modified|untracked)" })

    vim.api.nvim_create_user_command("FindHelp", function()
        M.help()
    end, { desc = "Pick help documentation" })

    vim.api.nvim_create_user_command("FindKeymaps", function()
        M.keymaps()
    end, { desc = "Pick keymaps" })

    vim.api.nvim_create_user_command("FindDiagnostics", function()
        M.diagnostics()
    end, { desc = "Pick diagnostics" })

    vim.api.nvim_create_user_command("ProjectRoot", function()
        vim.notify("Project root: " .. M.project_root(0), vim.log.levels.INFO)
    end, { desc = "Show detected project root" })
end

local function create_keymaps()
    -- Preserves existing <leader>pf, <leader>ps (normal), <leader>pk, <leader>vh, <leader>xx.
    vim.keymap.set("n", "<leader>pF", M.files_hidden, { desc = "Find project files (include hidden)" })
    vim.keymap.set("n", "<leader>pg", function()
        M.grep_live(false)
    end, { desc = "Live grep in project root" })
    vim.keymap.set("n", "<leader>pG", function()
        M.grep_live(true)
    end, { desc = "Live grep in project root (apply excludes)" })
    vim.keymap.set("n", "<leader>pw", M.grep_word, { desc = "Search word under cursor in project root" })
    vim.keymap.set("x", "<leader>ps", M.grep_visual, { desc = "Search selected visual text in project" })
    vim.keymap.set("n", "<leader>pb", M.buffers, { desc = "Pick open buffer" })
    vim.keymap.set("n", "<leader>pr", function()
        M.recent_files(false)
    end, { desc = "Pick recent files" })
    vim.keymap.set("n", "<leader>pR", function()
        M.recent_files(true)
    end, { desc = "Pick recent files in project" })
    vim.keymap.set("n", "<leader>pm", function()
        M.git_files("modified")
    end, { desc = "Pick modified Git files" })
    vim.keymap.set("n", "<leader>p/", M.buffer_lines, { desc = "Search lines in current buffer" })
    vim.keymap.set("n", "<leader>pl", M.resume, { desc = "Resume last picker" })
end

--- Setup finder module.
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
