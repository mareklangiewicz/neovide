assert(loadfile("lua/init.lua"))({
    neovide_channel_id = 1,
    neovide_version = "test",
    global_variable_settings = {},
    option_settings = {},
})
-- Standalone Neovim has no GUI channel for the quit handshake.
vim.api.nvim_clear_autocmds({ event = "VimLeavePre" })
local warnings, opened = {}, {}
vim.notify = function(msg)
    table.insert(warnings, msg)
end
vim.ui.open = function(uri)
    table.insert(opened, uri)
end
local file = vim.fn.tempname() .. " hello #%.txt"
vim.fn.writefile({ "one", "two", "three" }, file)
local from_fname = vim.uri and vim.uri.from_fname or vim.uri_from_fname
local uri = from_fname(file)
neovide.open_link(uri:gsub("^file:///", "file://" .. vim.fn.hostname() .. "/") .. "#L2", false)

assert(vim.uv.fs_realpath(vim.api.nvim_buf_get_name(0)) == vim.uv.fs_realpath(file))
assert(vim.fn.line(".") == 2)
assert(vim.fn.tabpagenr("$") == 1)
vim.cmd.enew()
vim.api.nvim_buf_set_name(0, "source")
neovide.open_link(uri, true)
assert(vim.fn.tabpagenr("$") == 2)
neovide.open_link(uri .. "#L3", true)
assert(vim.fn.tabpagenr("$") == 2 and vim.fn.line(".") == 3)
for _, target in ipairs({
    (uri:gsub("^file:///", "file://other.invalid/")),
    "javascript:alert(1)",
    "file:///tmp/absent%00",
    "file:///tmp/nonexistent-link-file",
    "https://example.org",
}) do
    neovide.open_link(target, true)
end
assert(#warnings == 5 and #opened == 0 and vim.fn.tabpagenr("$") == 2)

-- Neovim 0.12 returns backslashes on Windows, and Ex parsing can consume them.
local uris, name = vim.uri or vim, vim.uri and "to_fname" or "uri_to_fname"
local to_fname, has = uris[name], vim.fn.has
uris[name] = function(target)
    return (to_fname(target):gsub("/", "\\"))
end
vim.fn.has = function(feature)
    return feature == "win32" and 1 or has(feature)
end
vim.cmd.enew()
neovide.open_link(uri .. "#L2", false)
assert(vim.uv.fs_realpath(vim.api.nvim_buf_get_name(0)) == vim.uv.fs_realpath(file))
assert(#warnings == 5 and vim.fn.line(".") == 2)
vim.fn.delete(file)
