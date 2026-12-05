local OS = require('util.os')

--- Take an independent still photo with the built-in Compy camera.
---@return love.ImageData
return function(interrupt)
  if OS.get_name() ~= 'Android' then
    error("Take the photo on a Compy.", 2)
  end
  require('util.jni')
  jniSelfCheck()
  local env, activity = jniEnv(), jniActivity()
  local cls = env[0].GetObjectClass(env, activity)
  local method = env[0].GetMethodID(env, cls, 'compyCameraPhoto', '()[B')
  jniDropLocal(env, cls)
  if method == nil then
    env[0].ExceptionClear(env)
    jniDropLocal(env, activity)
    error("Update Compy IDE to use the camera.", 2)
  end
  local bytes = env[0].CallObjectMethodA(env, activity, method, nil)
  jniDropLocal(env, activity)
  jniCheck(env, 'compyCameraPhoto')
  if bytes == nil then error("The camera could not take a photo. Try again.", 2) end
  local size = env[0].GetArrayLength(env, bytes)
  if size <= 6 then
    local key = jniReadBytes(env, bytes, size)
    jniDropLocal(env, bytes)
    if key == '\0' then
      error("Compy IDE needs camera access. Ask the person who set up this Compy to allow it.", 2)
    end
    return interrupt(key)
  end
  local jpeg = jniReadBytes(env, bytes, size)
  jniDropLocal(env, bytes)
  if jpeg:byte(1) == 0 then
    interrupt('pause')
    jpeg = jpeg:sub(2)
  end
  local data = love.filesystem.newFileData(jpeg, 'photo.jpg')
  local ok, photo = pcall(love.image.newImageData, data)
  if not ok then error("The photo could not be read. Try taking another.", 2) end
  return photo
end
