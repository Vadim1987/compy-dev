return {
  format = "compy-api/v1",
  name = "compy-ide",
  title = "Compy 0.6.1 API Changes",
  description = [[These are the calls affected by the 0.6.1 changes to screen modes, program arguments, canvas backgrounds and concave polygon fills. You can use them at the console or in a project.]],
  reference = "doc/api.md",
  lockfile = "api/dependencies.lock.json",
  dependencies = {},
  surfaces = {
    ["ide.project"] = {
      title = "Console and program calls",
      files = {
        "api/compy.d.lua",
        "api/compy-graphics.d.lua",
        "api/console.d.lua",
        "api/love-compy.d.lua",
      },
      imports = {},
      exports = {{ kind = "global", name = "_G" }},
      profiles = {
        ["android-default"] = {
          title = "Compy",
          runner = "compy-android-ide",
          setupFixture = "ide.project.clean",
          features = {},
          luaVersion = "LuaJIT",
          required = true,
        },
      },
    },
  },
}
