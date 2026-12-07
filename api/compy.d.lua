---@meta

---@alias CompyScreenMode
---| "base" # Console text over the full-color canvas. The startup mode.
---| "view" # The full-color canvas alone.
---| "combined" # Console text over a 50% opaque terminal gray overlay.
---| "text" # Console text on an opaque terminal gray overlay.

compy = {}
compy.screen = {}

-- api: {"checks": ["screen.show"], "failures": [{"id": "invalid-mode", "condition": "The value is outside the four screen modes.", "channel": "raises", "checks": ["screen.show.invalid-mode"]}]}
---Select the mode at the prompt or in a program. Any other value raises
---an error. A program starts in text. Its first draw to the canvas selects
---view unless the program has chosen a mode. Pausing after drawing selects
---combined. A text-only program pauses in text. Continuing restores the
---mode that was active at the pause.
---@param mode CompyScreenMode
function compy.screen.show(mode) end

-- api: {"checks": ["screen.get-mode"]}
---Return the same mode name that the status line shows.
---@return CompyScreenMode mode
function compy.screen.getMode() end
