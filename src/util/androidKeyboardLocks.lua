-- Bits 0 and 1 carry Caps Lock and Num Lock respectively.
require('util.jni')
local method, legacy
return function()
  if method == false then return 0 end
  local env, activity = jniEnv(), jniActivity()
  if not method then
    local cls = env[0].GetObjectClass(env, activity)
    method = env[0].GetMethodID(env, cls, 'compyKeyboardLocks', '()I')
    if method == nil then
      env[0].ExceptionClear(env)
      legacy = true
      method = env[0].GetMethodID(env, cls, 'compyCapsLockOn', '()Z')
    end
    jniDropLocal(env, cls)
    if method == nil then
      env[0].ExceptionClear(env)
      jniDropLocal(env, activity)
      method = false
      return 0
    end
  end
  local bits
  if legacy then
    bits = env[0].CallBooleanMethodA(env, activity, method, nil)
  else
    bits = env[0].CallIntMethodA(env, activity, method, nil)
  end
  jniDropLocal(env, activity)
  jniCheck(env, 'keyboard locks')
  return bits
end
