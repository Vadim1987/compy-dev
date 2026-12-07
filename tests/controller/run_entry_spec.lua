-- Run an entry from the console, from a program and from Ctrl+R.

local K = require("tests.helpers.editor_keys")

local unrouted
local function reset(contents)
  K.reset(contents)
  local base, project = K.cc:get_base_env(), K.cc:get_project_env()
  unrouted = unrouted or { base.print, project.print }
  base.print, project.print = print, print
end

local function cleanup()
  if unrouted then
    K.cc:get_base_env().print = unrouted[1]
    K.cc:get_project_env().print = unrouted[2]
    unrouted = nil
  end
  K.cleanup()
end

local function run(line)
  K.type(line)
  K.keys("return")
  K.frame(100)
end

local function env()
  return K.cc:get_project_env()
end

local FILES = {
  ["main.lua"] = "which = 'main'\n",
  ["second.lua"] = "which = 'second'\n"
    .. "function love.update() ticks = (ticks or 0) + 1 end\n",
}

describe("run's second entry point #console", function()
  after_each(cleanup)

  it("opens the emulator's file at launch and in its live callback", function()
    reset({
      ["emulate.lua"] = [[
        local filename = ...
        dofile(filename)
        function love.keypressed(key)
          if key == "b" then blink(filename) end
        end
      ]],
      ["blink.lua"] = [[
        loaded = true
        dofile_count = select("#", ...)
        function blink(filename) flashed = filename end
      ]],
    })
    run("run(nil, 'emulate.lua', 'blink.lua')")
    assert.is_true(env().loaded)
    assert.equal(0, env().dofile_count)
    assert.is_nil(env().args)
    K.keys("b")
    assert.equal("blink.lua", env().flashed)
    K.keys("lctrl", "q")
    assert.is_nil(env().args)
    assert.is_nil(K.cc.launch_args)
  end)

  it("releases arguments when the entry finishes or fails", function()
    reset({
      ["done.lua"] = "print(...)",
      ["crash.lua"] = "error(...)",
      ["invalid.lua"] = "local =",
    })
    for _, file in ipairs({ "done.lua", "crash.lua", "invalid.lua" }) do
      run("run(nil, '" .. file .. "', 'value')")
      assert.is_falsy(K.cc.run_live, file)
      assert.is_nil(env().args, file)
      assert.is_nil(K.cc.launch_args, file)
    end
  end)

  it("restores original slots and count, including nils, on Ctrl+R", function()
    reset({ ["main.lua"] = [[
      received = { n = select("#", ...), ... }
      function love.update() end
    ]] })
    run("run(nil, nil, nil, {7}, nil, false, nil)")
    local first = env().received
    local passed_table = first[2]
    assert.same({ n = 5, [2] = {7}, [4] = false }, first)
    passed_table[1] = 8
    first.n, first[1], first[2], first[6] = 0, "changed", true, 12
    K.keys("lctrl", "r")
    K.frame()
    assert.are_not.equal(first, env().received)
    assert.same({ n = 5, [2] = {8}, [4] = false }, env().received)
    assert.equal(passed_table, env().received[2])
    K.keys("lctrl", "q")
    run("run()")
    assert.same({ n = 0 }, env().received)
    assert.is_nil(env().args)
  end)

  it("passes a program's new arguments through a deferred replacement", function()
    reset({ ["main.lua"] = [[
      local function add(x) return x + 1 end
      function love.keypressed()
        run("other", "second.lua", add, nil)
      end
    ]] })
    K.next_project("other", {
      ["main.lua"] = "",
      ["second.lua"] = [[
        local add, second = ...
        result = add(6)
        count = select("#", ...)
        extra = second
        function love.update() end
      ]],
    })
    run("run(nil, nil, 'first')")
    K.keys("b")
    K.frame()
    assert.equal("other", K.cc.model.projects.current.name)
    assert.equal(7, env().result)
    assert.equal(2, env().count)
    assert.is_nil(env().extra)
    K.keys("lctrl", "r")
    K.frame()
    assert.equal(7, env().result)
    assert.equal(2, env().count)
  end)

  it("runs a file of the open project as the program", function()
    reset(FILES)
    run("run(nil, 'second.lua')")
    assert.same("running", K.app_state())
    assert.same("second", env().which)
    K.frame()
    K.frame()
    assert.is_true((env().ticks or 0) >= 1)
    K.keys("lctrl", "q")
    assert.is_false(K.cc.run_live)
    assert.is_nil(env().which)
  end)

  it("refuses a file the project does not hold", function()
    reset(FILES)
    run("run(nil, 'nope.lua')")
    assert.truthy(K.console_text():find(
      "There is no nope.lua in this project.", 1, true))
    assert.is_falsy(K.cc.run_live)
  end)

  it("refuses a name a file cannot have", function()
    reset(FILES)
    run("run(nil, 'a/b.lua')")
    assert.truthy(K.console_text():find("Filename invalid", 1, true))
    assert.is_falsy(K.cc.run_live)
  end)

  it("restarts that entry point with Ctrl+R", function()
    reset(FILES)
    run("run(nil, 'second.lua')")
    env().which = 'changed'
    K.keys("lctrl", "r")
    K.frame()
    assert.same("running", K.app_state())
    assert.same("second", env().which)
    K.keys("lctrl", "q")
  end)

  --- the maintainer's ruling of November 16, 2026: Ctrl+T from
  --- the editor runs "main.lua only for now"
  it("runs main.lua with Ctrl+T from the editor after a second.lua"
    .. " run", function()
      local files = { ["main.lua"] = FILES["main.lua"]
        .. "function love.update() end\n" }
      files["second.lua"] = FILES["second.lua"]
      reset(files)
      run("run(nil, 'second.lua')")
      K.keys("lctrl", "q")
      run("edit('main.lua')")
      assert.same("editor", K.app_state())
      K.keys("lctrl", "t")
      K.frame()
      assert.same("main", env().which)
      K.keys("lctrl", "q")
    end)

  --- "Ctrl+R should do nothing at the console. End of story."
  it("does nothing with Ctrl+R with no live program", function()
    reset(FILES)
    run("x = 1")
    local before = K.console_text()
    K.type("draft")
    K.keys("lctrl", "r")
    K.frame()
    assert.is_falsy(K.cc.run_live)
    assert.same("ready", K.app_state())
    assert.is_nil(env().which)
    assert.same(before, K.console_text():gsub("draft$", ""))
    assert.same("draft", K.console_draft())
  end)

  it("does nothing with Ctrl+R in the editor", function()
    reset(FILES)
    K.open("main.lua")
    for _, typed in ipairs({ "", "y = 2" }) do
      K.type(typed)
      K.keys("lctrl", "r")
      K.frame()
      assert.same("editor", K.app_state())
      assert.is_falsy(K.cc.run_live)
      assert.is_nil(env().which)
      assert.same(typed, K.draft())
    end
  end)

  it("restarts a program idle behind the console with Ctrl+R",
    function()
      reset({ ["main.lua"] = "which = 'main'\n"
        .. "function love.keypressed() end\n",
        ["second.lua"] = "which = 'second'\n"
        .. "function love.keypressed() end\n" })
      run("run(nil, 'second.lua')")
      assert.same("ready", K.app_state())
      assert.is_true(K.cc.run_live)
      env().which = "changed"
      K.keys("lctrl", "r")
      K.frame()
      assert.same("second", env().which)
      K.keys("lctrl", "q")
    end)

  it("opens the project named first, then runs its file", function()
    reset(FILES)
    K.next_project("other", {
      ["main.lua"] = "which = 'other main'\n",
      ["second.lua"] = "which = 'other second'\n"
        .. "function love.update() end\n",
    })
    run("run('other', 'second.lua')")
    assert.same("other", K.cc.model.projects.current.name)
    assert.same("other second", env().which)
    K.keys("lctrl", "q")
  end)

  it("refuses a file the named project lacks, and stays", function()
    reset(FILES)
    K.next_project("other", { ["main.lua"] = "which = 1\n" })
    run("run('other', 'second.lua')")
    assert.same(K.PROJECT, K.cc.model.projects.current.name)
    assert.truthy(K.console_text():find(
      "There is no second.lua in this project.", 1, true))
    assert.is_falsy(K.cc.run_live)
  end)

  it("refuses a folder before the program it would replace is touched",
    function()
      local files = { ["assets/a.png"] = "png",
        ["idle.lua"] = "which = 'idle'\nargument = ...\nfunction love.update()\n"
          .. "  if go then go = false; run(nil, 'assets', 2) end\nend\n" }
      for k, v in pairs(FILES) do files[k] = v end
      reset(files)
      run("run(nil, 'idle.lua', 1)")
      --- the program's own run(), which replaces it when it can
      env().go = true
      K.frame()
      assert.same("idle", env().which)
      assert.equal(1, env().argument)
      K.keys("lctrl", "r")
      K.frame()
      assert.equal(1, env().argument)
      assert.truthy(K.console_text():find(
        "There is no assets in this project.", 1, true),
        K.console_text())
    end)

  --- the entry point is remembered while its project stays
  --- open; opening a project starts from main.lua again
  --- the entry point "should only be remembered as long as the
  --- program is running from a particular entry point"
  it("restarts main.lua after Ctrl+Q and run()", function()
    reset(FILES)
    run("run(nil, 'second.lua')")
    K.keys("lctrl", "q")
    K.write_outside("main.lua", "which = 'main'\n"
      .. "function love.update() end\n")
    run("run()")
    env().which = "changed"
    K.keys("lctrl", "r")
    K.frame()
    assert.same("main", env().which)
    K.keys("lctrl", "q")
  end)

  it("leaves run() to main.lua", function()
    reset(FILES)
    run("run(nil, 'second.lua')")
    K.keys("lctrl", "q")
    run("run()")
    assert.same("main", env().which)
  end)
end)

describe("a shortcut during a top-level camera call #console", function()
  local original, attempts, key
  before_each(function()
    original = package.loaded["util.camera"]
    attempts = 0
    package.loaded["util.camera"] = function(interrupt)
      attempts = attempts + 1
      if attempts == 1 then interrupt(key) end
      return true
    end
    reset({ ["main.lua"] = "function compy.before_exit() compy.camera.newPhoto() end\n"
      .. "photo = compy.camera.newPhoto()\nfunction love.update() end\n" })
  end)

  after_each(function()
    package.loaded["util.camera"] = original
    cleanup()
  end)

  it("runs the exit hook before stopping with Ctrl+Q", function()
    key = "q"
    run("run()")
    assert.same(1, attempts)
    K.keys("q")
    assert.same(2, attempts)
    assert.is_false(K.cc.run_live)
  end)

  it("runs the exit hook and restarts the entry with Ctrl+R", function()
    key = "r"
    run("run()")
    assert.same(1, attempts)
    K.keys("r")
    K.frame()
    assert.same(3, attempts)
    assert.same("running", K.app_state())
    K.keys("lctrl", "q")
  end)
  it("finishes the photo and resumes the program after Ctrl+Pause", function()
    key = "pause"
    run("run()")
    K.keys("pause")
    K.cc:suspend()
    assert.same("inspect", K.app_state())
    run("continue()")
    assert.same("running", K.app_state())
    assert.is_true(env().photo)
    assert.is_function(env().love.update)
    K.keys("lctrl", "q")
  end)
end)
