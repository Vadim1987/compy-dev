local OS = require('util.os')

--- Take an independent still photo with the built-in Compy camera.
---@return love.ImageData
return function()
  if OS.get_name() ~= 'Android' then
    error("Use a Compy with a built-in camera to take a photo.", 2)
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
    error("Update Compy to take a photo.", 2)
  end
  local bytes = env[0].CallObjectMethodA(env, activity, method, nil)
  jniDropLocal(env, activity)
  jniCheck(env, 'compyCameraPhoto')
  if bytes == nil then error("The camera could not take a photo. Try again.", 2) end
  local size = env[0].GetArrayLength(env, bytes)
  if size == 1 then
    jniDropLocal(env, bytes)
    error("Give Compy IDE camera access and try again.", 2)
  end
  local jpeg = jniReadBytes(env, bytes, size)
  jniDropLocal(env, bytes)
  return love.image.newImageData(love.filesystem.newFileData(jpeg, 'photo.jpg'))
end
