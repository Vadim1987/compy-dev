---@meta

-- api: {"checks": ["console.run", "console.run.entry-varargs", "console.run.restart-varargs"], "failures": [{"id": "already-running", "condition": "Called at the prompt during a live or paused program.", "channel": "device", "checks": ["console.run.already-running"]}, {"id": "missing-project-or-entry", "condition": "The requested project or entry cannot be loaded.", "channel": "device", "checks": ["console.run.refused"]}]}
---Start a program with fresh variables and a blank canvas. A missing project
---or entry is refused before the current program ends. A program can replace
---itself with run. At the prompt a live or paused program must stop first.
---
---The entry reads the values after its filename using Lua varargs. With
---`run(nil, "demo.lua", "Sam", nil)`, the entry can read `local name = ...`.
---Its callbacks can use that local. At the top of the file,
---`select("#", ...)` counts both arguments, including the trailing nil.
---Ctrl+R restarts the entry with its original arguments.
---@param name? string Existing project. Defaults to the open project.
-- api.param: {"default": "main.lua"}
---@param entry? string Project filename. Defaults to main.lua.
---@param ... any Arguments to the entry chunk, in order.
function run(name, entry, ...) end

---Alias for run.
run_project = run
