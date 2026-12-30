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
local buf = vim.api.nvim_get_current_buf()
neovide.open_link(uri:gsub("^file:///", "file://" .. vim.fn.hostname() .. "/") .. "#L2")

assert(vim.uv.fs_realpath(vim.api.nvim_buf_get_name(0)) == vim.uv.fs_realpath(file))
assert(vim.fn.line(".") == 2)
assert(vim.api.nvim_buf_is_valid(buf) and vim.fn.tabpagenr("$") == 2)
for _, target in ipairs({ "https://example.org/a?b=c", "http://example.org" }) do
    neovide.open_link(target)
    assert(opened[#opened] == target)
end
for _, target in ipairs({
    (uri:gsub("^file:///", "file://other.invalid/")),
    "javascript:alert(1)",
    "file:///tmp/absent%00",
    "file:///tmp/nonexistent-link-file",
    "https://example.org/\n",
}) do
    neovide.open_link(target)
end
assert(#warnings == 5 and #opened == 2 and vim.fn.tabpagenr("$") == 2)
vim.fn.delete(file)
