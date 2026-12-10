if vim.g.loaded_six_seven == 1 then return end
if vim.fn.has("nvim-0.10") == 0 then
  vim.notify("six-seven.nvim requires Neovim 0.10 or later", vim.log.levels.WARN)
  return
end
if vim.fn.exists(":SixSeven") == 2 then return end
vim.g.loaded_six_seven = 1

vim.api.nvim_create_user_command("SixSeven", function()
  require("six_seven_nvim").play()
end, { desc = "Play the 6–7 hand animation" })

-- Ex treats a bare number as a line address. Leave existing Enter mappings in place.
if vim.g.six_seven_enable_alias == false or vim.g.six_seven_enable_alias == 0 then return end
if next(vim.fn.maparg("<CR>", "c", false, true)) ~= nil then return end
vim.keymap.set("c", "<CR>", function()
  if vim.fn.getcmdtype() == ":" and vim.fn.getcmdline() == "67" then return "<End><C-U>SixSeven<CR>" end
  return "<CR>"
end, { expr = true, desc = "Run the hand animation on :67" })

