# Camera

Call `compy.camera.newPhoto()` with no arguments to take a photo with
Compy's built-in camera. It waits for the capture and returns a LÖVE
`ImageData`. Each call takes a new photo. You can keep reading or changing
the pixels in an earlier photo.

This program prints the color of the top-left pixel and draws the photo.

```lua
local photo = compy.camera.newPhoto()
local red, green, blue = photo:getPixel(0, 0)
print(red, green, blue)
local picture = love.graphics.newImage(photo)

function love.draw()
  love.graphics.draw(picture)
end
```

You can also take a photo from the console. Enter
`photo = compy.camera.newPhoto()`, then `print(photo:getPixel(0, 0))` to
read its top-left pixel.

If Compy cannot take or read a photo, the call raises an error. If Compy
asks for camera access, ask the person who set it up to allow Compy IDE to
use the camera.
