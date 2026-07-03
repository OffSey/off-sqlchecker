---@param ... any
Debug = function(...)
    if Config.Debug then
        print('[^5DEBUG^0]', ...)
    end
end

---@param ... any
Error = function(...)
    print('[^1ERROR^0]^1', ..., '^0')
end

---@param ... any
Warn = function(...)
    print('[^3WARN^0]', ..., '^0')
end

---@param ... any
Info = function(...)
    if Config.Debug then
        print('[^2INFO^0]', ..., '^0')
    end
end
