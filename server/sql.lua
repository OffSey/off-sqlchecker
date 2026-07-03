SQL = {}

local _mysqlReady   = false
local _pendingInits = {}
local _processing   = false

local function _checkColumn(tableName, col)
    local exists = MySQL.scalar.await(
        [[SELECT COUNT(*) FROM information_schema.COLUMNS
          WHERE TABLE_SCHEMA = DATABASE()
          AND   TABLE_NAME   = ?
          AND   COLUMN_NAME  = ?]],
        { tableName, col.name }
    )

    if (exists or 0) == 0 then
        Warn(('[SQL] Missing column `%s`.`%s` -> ALTER TABLE...'):format(tableName, col.name))
        local ok, err = pcall(MySQL.query.await,
            ('ALTER TABLE `%s` ADD COLUMN %s'):format(tableName, col.definition),
            {}
        )
        if ok then
            Info(('[SQL] Column `%s`.`%s` added.'):format(tableName, col.name))
        else
            Error(('[SQL] Failed to add `%s`.`%s`: %s'):format(tableName, col.name, tostring(err)))
        end
    else
        Debug(('[SQL] Column `%s`.`%s` OK.'):format(tableName, col.name))
    end
end

local function _checkTable(def)
    local exists = MySQL.scalar.await(
        [[SELECT COUNT(*) FROM information_schema.TABLES
          WHERE TABLE_SCHEMA = DATABASE()
          AND   TABLE_NAME   = ?]],
        { def.name }
    )

    if (exists or 0) == 0 then
        if not def.create or def.create == '' then
            Warn(('[SQL] Table `%s` not found and no create statement provided, skipping.'):format(def.name))
            return
        end

        Warn(('[SQL] Table `%s` not found -> creating...'):format(def.name))
        local ok, err = pcall(MySQL.query.await, def.create, {})
        if ok then
            Info(('[SQL] Table `%s` created.'):format(def.name))
        else
            Error(('[SQL] Failed to create `%s`: %s'):format(def.name, tostring(err)))
            return
        end
    else
        Info(('[SQL] Table `%s` OK.'):format(def.name))
    end

    if def.columns then
        for _, col in ipairs(def.columns) do
            _checkColumn(def.name, col)
        end
    end
end

local function _processQueue()
    if _processing or #_pendingInits == 0 then return end
    _processing = true

    local current = table.remove(_pendingInits, 1)

    local ok, err = pcall(function()
        for _, def in ipairs(current.tables) do
            _checkTable(def)
        end
    end)

    if not ok then
        Error('[SQL] Error while processing a SQL.init: ' .. tostring(err))
    end

    if current.cb then
        local cbOk, cbErr = pcall(current.cb)
        if not cbOk then
            Error('[SQL] Error inside SQL.init callback: ' .. tostring(cbErr))
        end
    end

    _processing = false

    if #_pendingInits > 0 then
        _processQueue()
    end
end

---@param tables table
---@param cb? function
function SQL.init(tables, cb)
    table.insert(_pendingInits, { tables = tables, cb = cb })

    if _mysqlReady then
        _processQueue()
    else
        MySQL.ready(function()
            _mysqlReady = true
            _processQueue()
        end)
    end
end

---@param cb function
function SQL.onReady(cb)
    if _mysqlReady and #_pendingInits == 0 and not _processing then
        pcall(cb)
    else
        table.insert(_pendingInits, { tables = {}, cb = cb })
        if _mysqlReady then _processQueue() end
    end
end

---@param query string
---@param params? table
---@return table|nil
function SQL.fetchOne(query, params)
    return MySQL.single.await(query, params or {})
end

---@param query string
---@param params? table
---@return table
function SQL.fetchAll(query, params)
    return MySQL.query.await(query, params or {})
end

---@param query string
---@param params? table
---@return any
function SQL.scalar(query, params)
    return MySQL.scalar.await(query, params or {})
end

---@param query string
---@param params? table
---@return number
function SQL.insert(query, params)
    return MySQL.insert.await(query, params or {})
end

---@param query string
---@param params? table
---@return number
function SQL.update(query, params)
    return MySQL.update.await(query, params or {})
end

---@param query string
---@param params? table
---@return table
function SQL.execute(query, params)
    return MySQL.query.await(query, params or {})
end

---@param query string
---@param params? table
---@return any
function SQL.prepare(query, params)
    return MySQL.prepare.await(query, params or {})
end

exports('init', function(tables, cb) return SQL.init(tables, cb) end)
exports('onReady', function(cb) return SQL.onReady(cb) end)
exports('fetchOne', function(query, params) return SQL.fetchOne(query, params) end)
exports('fetchAll', function(query, params) return SQL.fetchAll(query, params) end)
exports('scalar', function(query, params) return SQL.scalar(query, params) end)
exports('insert', function(query, params) return SQL.insert(query, params) end)
exports('update', function(query, params) return SQL.update(query, params) end)
exports('execute', function(query, params) return SQL.execute(query, params) end)
exports('prepare', function(query, params) return SQL.prepare(query, params) end)
