local api = vim.api
local ns = api.nvim_create_namespace "SixSevenPixels"
local duration = 3600
local active

-- Left hand, palm up. The right hand uses the same sprite reflected.
local hand = {
  "         oo",
  "        oHHo",
  "        oHSo",
  "       oHHSo",
  "       oHSooooooo",
  "   oooooHSHHHHHHHo",
  "  oLCCCoHHSSSSSSooo",
  " oLCCCCoHSSSSHHHHHHo",
  " oCCLLCoSSSSSSSSooo",
  " oCCCLCoSSSDDDDDo",
  "  occcocDDDDDoo",
  "   oooooooooo",
}
local hand_width = 20

local function theme_color(group, attribute, fallback)
  return api.nvim_get_hl(0, { name = group, link = false })[attribute] or fallback
end

local rgb_shifts = { 16, 8, 0 }

local function channel(color, shift)
  return bit.band(bit.rshift(color, shift), 255) / 255
end

local function to_linear(value)
  return value <= 0.04045 and value / 12.92 or ((value + 0.055) / 1.055) ^ 2.4
end

local function to_srgb(value)
  return value <= 0.0031308 and value * 12.92 or 1.055 * value ^ (1 / 2.4) - 0.055
end

local function blend(from, to, amount, linear)
  local color = 0
  for _, shift in ipairs(rgb_shifts) do
    local a = bit.band(bit.rshift(from, shift), 255)
    local b = bit.band(bit.rshift(to, shift), 255)
    local value = a + (b - a) * amount
    if linear then
      a, b = to_linear(a / 255), to_linear(b / 255)
      value = to_srgb(a + (b - a) * amount) * 255
    end
    color = color + bit.lshift(math.floor(value + 0.5), shift)
  end
  return color
end

local function luminance(color)
  return 0.2126 * to_linear(channel(color, 16))
    + 0.7152 * to_linear(channel(color, 8))
    + 0.0722 * to_linear(channel(color, 0))
end

local function palette()
  local light = vim.o.background == "light"
  local normal = theme_color("Normal", "bg", light and 0xeeeeee or 0x222222)
  local surface = theme_color("NormalFloat", "bg", normal)
  local text = theme_color("Normal", "fg", light and 0x222222 or 0xeeeeee)
  local hand = theme_color("Special", "fg", text)
  local trim = theme_color("Title", "fg", hand)
  local sleeve = theme_color("String", "fg", text)
  local linear = vim.g.colors_name ~= "miasma"

  if linear then
    local backdrop = luminance(surface)
    local function contrast(color)
      local brightness = luminance(color)
      return (math.max(brightness, backdrop) + 0.05) / (math.min(brightness, backdrop) + 0.05)
    end

    if contrast(text) < 4.5 then
      text = contrast(0xffffff) > contrast(0) and 0xffffff or 0
    end

    local function visible(accent)
      if contrast(accent) >= 3.05 then return accent end

      -- Use the smallest adjustment toward the theme foreground that clears the contrast threshold.
      local low, high = 0, 1
      for _ = 1, 8 do
        local middle = (low + high) / 2
        if contrast(blend(accent, text, middle, true)) >= 3.05 then
          high = middle
        else
          low = middle
        end
      end
      return blend(accent, text, high, true)
    end

    hand, sleeve, trim = visible(hand), visible(sleeve), visible(trim)
  end

  return {
    [" "] = surface,
    o = blend(surface, hand, 0.28, linear),
    H = blend(hand, text, 0.50, linear),
    S = hand,
    D = blend(surface, hand, 0.63, linear),
    L = blend(sleeve, text, 0.35, linear),
    C = sleeve,
    c = blend(surface, sleeve, 0.51, linear),
    g = blend(surface, trim, 0.50, linear),
    s = blend(surface, text, 0.12, linear),
  }, text, blend(surface, trim, 0.58, linear)
end

local function play()
  if active and api.nvim_win_is_valid(active) then api.nvim_win_close(active, true) end

  local colors, text, border_color = palette()
  api.nvim_set_hl(0, "SixSevenBackdrop", { fg = text, bg = colors[" "] })
  api.nvim_set_hl(0, "SixSevenBorder", { fg = border_color, bg = colors[" "] })

  -- Two vertical pixels fit in one terminal cell using the upper half block.
  local groups = {}
  local function pixel_group(upper, lower)
    local key = upper .. lower
    if not groups[key] then
      local group = ("SixSevenPixel%d_%d"):format(upper:byte(), lower:byte())
      api.nvim_set_hl(0, group, { fg = colors[upper], bg = colors[lower] })
      groups[key] = group
    end
    return groups[key]
  end

  local buf = api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  local available = math.max(1, vim.o.lines - vim.o.cmdheight - 1)
  local border = vim.o.columns >= 48 and available >= 15
  local inset = border and 2 or 0
  local width = math.min(50, vim.o.columns - inset)
  local height = math.min(13, available - inset)
  local win = api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    row = math.floor((available - height - inset) / 2),
    col = math.floor((vim.o.columns - width - inset) / 2),
    style = "minimal",
    border = border and "rounded" or "none",
    zindex = 60,
  })
  active = win
  vim.wo[win].winhighlight = "Normal:SixSevenBackdrop,NormalNC:SixSevenBackdrop,FloatBorder:SixSevenBorder"
  vim.wo[win].winblend = 0
  vim.wo[win].wrap = false
  vim.wo[win].scrolloff = 0
  vim.wo[win].sidescrolloff = 0

  local function close()
    if api.nvim_win_is_valid(win) then api.nvim_win_close(win, true) end
    if active == win then active = nil end
  end

  for _, key in ipairs { "q", "<Esc>" } do
    vim.keymap.set("n", key, close, { buffer = buf, nowait = true })
  end

  local started = vim.uv.hrtime()
  local last_shift
  local function frame()
    if not api.nvim_win_is_valid(win) or not api.nvim_buf_is_valid(buf) then return end
    local elapsed = (vim.uv.hrtime() - started) / 1e6
    if elapsed >= duration then
      close()
      return
    end

    local amplitude = math.min(4, math.max(0, height - 7))
    local shift = math.floor(amplitude * math.sin(elapsed * 2 * math.pi / 900) + 0.5)
    if shift ~= last_shift then
      last_shift = shift
      local pixels = {}
      for y = 1, 2 * height do pixels[y] = {} end

      local gap = width >= 46 and 4 or 2
      local left = math.floor((width - 2 * hand_width - gap) / 2)
      local top = math.floor((2 * height - #hand) / 2)
      local function draw(mirror, offset)
        local function plot(x, y, color)
          local col = mirror and width + 1 - left - x or left + x
          if pixels[y] and col >= 1 and col <= width then pixels[y][col] = color end
        end

        if height >= 12 then
          local radius = 6 + math.floor(offset / 2)
          for x = 10 - radius, 10 + radius do plot(x, 2 * height - 2, "s") end
          if offset <= -2 then
            plot(5, top + offset + 2, "g")
            plot(5, top + offset + 3, "g")
            plot(3, top + offset + 5, "g")
          end
        end
        for y, row in ipairs(hand) do
          for x, color in row:gmatch("()(%S)") do plot(x, top + y + offset, color) end
        end
      end

      draw(false, -shift)
      draw(true, shift)

      local lines, marks = {}, {}
      for row = 1, height do
        local cells, col = {}, 0
        for x = 1, width do
          local upper = pixels[row * 2 - 1][x] or " "
          local lower = pixels[row * 2][x] or " "
          local cell = upper == lower and " " or "▀"
          cells[x] = cell
          if upper ~= " " or lower ~= " " then
            marks[#marks + 1] = { row - 1, col, col + #cell, pixel_group(upper, lower) }
          end
          col = col + #cell
        end
        lines[row] = table.concat(cells)
      end

      vim.bo[buf].modifiable = true
      api.nvim_buf_set_lines(buf, 0, -1, false, lines)
      vim.bo[buf].modifiable = false
      api.nvim_buf_clear_namespace(buf, ns, 0, -1)
      for _, mark in ipairs(marks) do
        api.nvim_buf_set_extmark(buf, ns, mark[1], mark[2], { end_col = mark[3], hl_group = mark[4] })
      end
    end

    vim.defer_fn(frame, math.min(25, math.ceil(duration - elapsed)))
  end

  frame()
end

return { play = play }
