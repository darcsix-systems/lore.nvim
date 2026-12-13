-- Every test name starts with the behaviour ID it verifies (docs/BEHAVIOURS.md).
local H = dofile("tests/helpers.lua")
local expect = MiniTest.expect
local child = MiniTest.new_child_neovim()

local T = MiniTest.new_set({ hooks = { post_once = child.stop } })

T["B-LSP-001: nothing starts before a command, even with a Markdown buffer open"] = function()
  H.start(child)
  child.lua([[_G.edit("a.md", "markdown")]])
  vim.uv.sleep(300)
  expect.equality(child.lua_get("_G.clients()"), 0)
  expect.equality(child.lua_get("vim.uv.fs_stat(_G.log) == nil"), true)
end

T["B-LSP-002: :Lore preview starts the client for the buffer, and later buffers attach too"] = function()
  H.start(child)
  local uri = child.lua_get([[_G.edit("a.md", "markdown")]])
  child.cmd("Lore preview")
  H.wait(child, "#_G.opened == 1")
  local methods = child.lua_get("_G.methods()")
  expect.equality(methods[1], "initialize")
  local opened = vim.tbl_filter(function(m)
    return m.method == "textDocument/didOpen"
  end, child.lua_get("_G.messages()"))
  expect.equality(opened[1].params.textDocument.uri, uri)
  local uri2 = child.lua_get([[_G.edit("b.adoc", "asciidoc")]])
  H.wait(
    child,
    ([[vim.iter(_G.messages()):any(function(m) return m.method == "textDocument/didOpen" and m.params.textDocument.uri == %q end)]]):format(
      uri2
    )
  )
  expect.equality(child.lua_get("_G.clients()"), 1)
end

T["B-LSP-003: a server with a protocol this plugin does not know is refused, naming both versions"] = function()
  for _, case in ipairs({
    { "2", "protocol 2.*understands 1.*Update lore.nvim" },
    { "none", "no editor protocol.*Update lore" },
  }) do
    H.start(child, { FAKE_LORE_PROTOCOL = case[1] })
    child.lua([[_G.edit("a.md", "markdown")]])
    child.cmd("Lore preview")
    H.wait(child, "#_G.notes > 0")
    local note = child.lua_get("_G.notes[1]")
    expect.equality(note.level, vim.log.levels.ERROR)
    expect.no_equality(note.msg:match(case[2]), nil)
    H.wait(child, "_G.clients() == 0")
    expect.equality(child.lua_get("#_G.opened"), 0)
  end
end

T["B-LSP-003: the protocol check, alone"] = function()
  local lsp = dofile("lua/lore/lsp.lua")
  expect.equality(
    { lsp.check_protocol({ capabilities = { experimental = { lore = { protocolVersion = 1 } } } }) },
    { true, 1 }
  )
  expect.equality(
    { lsp.check_protocol({ capabilities = { experimental = { lore = { protocolVersion = 3 } } } }) },
    { false, 3 }
  )
  expect.equality({ lsp.check_protocol({ capabilities = {} }) }, { false, nil })
  expect.equality({ lsp.check_protocol(nil) }, { false, nil })
  expect.equality(
    {
      lsp.check_protocol({ capabilities = { experimental = { lore = { protocolVersion = "1" } } } }),
    },
    { false, nil }
  )
end

T["B-LSP-004: with autostart, Markdown and AsciiDoc buffers attach when they open"] = function()
  H.start(child, nil, "{ autostart = true }")
  child.lua([[_G.edit("a.md", "markdown")]])
  H.wait(child, "_G.clients() == 1")
  child.lua([[_G.edit("notes.txt", "text")]])
  vim.uv.sleep(200)
  local opened = vim.tbl_filter(function(m)
    return m.method == "textDocument/didOpen"
  end, child.lua_get("_G.messages()"))
  expect.equality(#opened, 1)
  expect.equality(child.lua_get("#_G.opened"), 0)
end

T["B-LSP-005: :Lore stop shuts the server down and stops it starting again"] = function()
  H.start(child)
  child.lua([[_G.edit("a.md", "markdown")]])
  child.cmd("Lore preview")
  H.wait(child, "#_G.opened == 1")
  child.cmd("Lore stop")
  H.wait(child, "_G.clients() == 0")
  H.wait(child, [[vim.tbl_contains(_G.methods(), "exit")]])
  expect.equality(vim.tbl_contains(child.lua_get("_G.methods()"), "shutdown"), true)
  child.lua([[_G.edit("b.md", "markdown")]])
  vim.uv.sleep(300)
  expect.equality(child.lua_get("_G.clients()"), 0)
end

T["B-PRV-001: preview asks for lore.openPreview with the buffer's URI and opens the link it returns, each time"] = function()
  H.start(child)
  local uri = child.lua_get([[_G.edit("a.md", "markdown")]])
  child.cmd("Lore preview")
  H.wait(child, "#_G.opened == 1")
  child.lua([[vim.keymap.set("n", "<F5>", "<Plug>(lore-preview)")]])
  child.type_keys("<F5>")
  H.wait(child, "#_G.opened == 2")
  expect.equality(
    child.lua_get("_G.opened"),
    { "http://127.0.0.1:1/?t=fake-1", "http://127.0.0.1:1/?t=fake-2" }
  )
  local cmds = vim.tbl_filter(function(m)
    return m.method == "workspace/executeCommand"
  end, child.lua_get("_G.messages()"))
  expect.equality(#cmds, 2)
  expect.equality(cmds[1].params, { command = "lore.openPreview", arguments = { uri } })
end

T["B-PRV-002: preview refuses a buffer that is not Markdown or AsciiDoc, and starts nothing"] = function()
  H.start(child)
  child.lua([[_G.edit("x.lua", "lua")]])
  child.cmd("Lore preview")
  local note = child.lua_get("_G.notes[1]")
  expect.equality(note.level, vim.log.levels.ERROR)
  expect.no_equality(note.msg:match("Markdown and AsciiDoc, not lua"), nil)
  vim.uv.sleep(200)
  expect.equality(child.lua_get("_G.clients()"), 0)
end

T["B-PRV-003: an error from lore is shown with lore's own words"] = function()
  H.start(child, { FAKE_LORE_FAIL = "port in use" })
  child.lua([[_G.edit("a.md", "markdown")]])
  child.cmd("Lore preview")
  H.wait(child, "#_G.notes > 0")
  local note = child.lua_get("_G.notes[1]")
  expect.equality(note.level, vim.log.levels.ERROR)
  expect.no_equality(note.msg:match("could not open the preview: port in use"), nil)
  expect.equality(child.lua_get("#_G.opened"), 0)
end

T["B-PRV-004: when no browser opens, the link is shown to open by hand"] = function()
  H.start(child, nil, [[{ open = function() return false, "no xdg-open" end }]])
  child.lua([[_G.edit("a.md", "markdown")]])
  child.cmd("Lore preview")
  H.wait(child, "#_G.notes > 0")
  local note = child.lua_get("_G.notes[1]")
  expect.equality(note.level, vim.log.levels.WARN)
  expect.no_equality(note.msg:match("no xdg%-open"), nil)
  expect.no_equality(note.msg:match("http://127%.0%.0%.1:1/%?t=fake%-1"), nil)
end

local function cursors()
  return vim.tbl_filter(function(m)
    return m.method == "lore/cursor"
  end, child.lua_get("_G.messages()"))
end

T["B-CUR-001: after a preview, cursor moves and buffer switches send lore/cursor with a 0-based line"] = function()
  H.start(child)
  local uri = child.lua_get([[_G.edit("a.md", "markdown")]])
  child.cmd("Lore preview")
  H.wait(child, "#_G.opened == 1")
  H.wait(child, [[vim.tbl_contains(_G.methods(), "lore/cursor")]])
  expect.equality(cursors()[1].params, { textDocument = { uri = uri }, line = 0 })
  child.lua([[vim.api.nvim_win_set_cursor(0, { 4, 0 })]])
  H.wait(
    child,
    [[vim.iter(_G.messages()):any(function(m) return m.method == "lore/cursor" and m.params.line == 3 end)]]
  )
  local uri2 = child.lua_get([[_G.edit("b.md", "markdown")]])
  H.wait(
    child,
    ([[vim.iter(_G.messages()):any(function(m) return m.method == "lore/cursor" and m.params.textDocument.uri == %q end)]]):format(
      uri2
    )
  )
end

T["B-CUR-001: quick moves are folded into one message"] = function()
  H.start(child, nil, "{ cursor_debounce_ms = 200 }")
  child.lua([[_G.edit("a.md", "markdown")]])
  child.cmd("Lore preview")
  H.wait(child, "#_G.opened == 1")
  H.wait(child, [[vim.tbl_contains(_G.methods(), "lore/cursor")]])
  local before = #cursors()
  child.lua(
    [[for l = 1, 5 do vim.api.nvim_win_set_cursor(0, { l, 0 }); vim.api.nvim_exec_autocmds("CursorMoved", {}) end]]
  )
  vim.uv.sleep(500)
  local after = cursors()
  expect.equality(#after, before + 1)
  expect.equality(after[#after].params.line, 4)
end

T["B-CUR-002: no cursor messages before a preview has been opened"] = function()
  H.start(child, nil, "{ autostart = true }")
  child.lua([[_G.edit("a.md", "markdown")]])
  H.wait(child, "_G.clients() == 1")
  child.lua([[vim.api.nvim_win_set_cursor(0, { 3, 0 })]])
  vim.uv.sleep(200)
  expect.equality(#cursors(), 0)
end

T["B-CMD-001: an unknown subcommand lists the right ones, and completion offers them"] = function()
  H.start(child)
  child.cmd("Lore nonsense")
  expect.no_equality(child.lua_get("_G.notes[1].msg"):match("Use one of: preview, stop"), nil)
  expect.equality(
    child.lua_get([[vim.fn.getcompletion("Lore ", "cmdline")]]),
    { "preview", "stop" }
  )
  expect.equality(child.lua_get([[vim.fn.getcompletion("Lore pr", "cmdline")]]), { "preview" })
end

return T
