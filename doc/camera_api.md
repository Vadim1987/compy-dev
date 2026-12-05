# Camera

Call `compy.camera.newPhoto()` on a Compy to take a photo with the built-in
camera. It takes no arguments and returns a new LÖVE `ImageData` object.
You can keep the photo and take another. Each photo keeps its own pixels.

Read the color at the top left and draw the same photo on the screen.

```lua
local photo = compy.camera.newPhoto()
local red, green, blue = photo:getPixel(0, 0)
print(red, green, blue)
local picture = love.graphics.newImage(photo)

function love.draw()
  love.graphics.draw(picture)
end
```

The program waits for the photo. If Compy cannot take one, the call raises
an error and you can try again. If the message asks for camera access,
restore the IDE's camera permission before trying again.
