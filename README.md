# off-sqlchecker

A lightweight SQL wrapper for FiveM built on top of [oxmysql](https://github.com/overextended/oxmysql).

It gives you two things:

- A clean set of query helpers (`fetchOne`, `fetchAll`, `scalar`, `insert`, `update`, `execute`, `prepare`).
- An automatic schema checker. On startup it verifies that your tables exist, creates them if needed, and checks every declared column, adding any that are missing with `ALTER TABLE`. This means you can ship a resource that repairs its own database schema without asking the user to import anything by hand.

## Requirements

- [oxmysql](https://github.com/overextended/oxmysql)

## Installation

1. Download the resource and drop it in your `resources` folder.
2. Make sure `oxmysql` starts before this resource.
3. Add it to your `server.cfg`:

```cfg
ensure oxmysql
ensure off-sqlchecker
```

## Configuration

`config.lua`:

```lua
Config = {}

Config.Debug = true

Config.VersionCheck = true
```

- `Config.Debug` - enables `Debug` and `Info` logging. Set it to `false` in production.
- `Config.VersionCheck` - enables the GitHub version check on startup.

## Usage

This resource is server side only. You can use it in two ways: through the global `SQL` table (if the resource is loaded in the same environment) or through exports (recommended, from any other resource).

### Global table

```lua
local user = SQL.fetchOne('SELECT * FROM users WHERE identifier = ?', { identifier })
```

### Exports

```lua
local user = exports['off-sqlchecker']:fetchOne('SELECT * FROM users WHERE identifier = ?', { identifier })
```

## Schema checking

`SQL.init` takes a list of table definitions and an optional callback that runs once every table and column has been verified. Each definition has:

- `name` - the table name.
- `create` - the `CREATE TABLE` statement used when the table does not exist. Can be omitted (or left empty) if you only want to check columns on an existing table.
- `columns` - a list of `{ name, definition }` entries. `name` is the column name, `definition` is the SQL fragment used inside `ADD COLUMN` when the column is missing.

Calls to `SQL.init` are queued and processed one at a time once the database is ready, so it is safe to call from multiple resources.

### Example: add a column to an existing table

```lua
SQL.init({
    {
        name   = 'users',
        create = '',
        columns = {
            { name = 'zone_gf', definition = '`zone_gf` INT NULL DEFAULT NULL' }
        }
    }
}, function()
    Info('[ZoneGF] Column zone_gf verified.')
end)
```

### Example: create tables and verify columns

```lua
SQL.init({
    {
        name   = 'tebex_accounts',
        create = [[
            CREATE TABLE IF NOT EXISTS `tebex_accounts` (
                `steam`        varchar(50) NOT NULL DEFAULT '0',
                `investisseur` varchar(50) NOT NULL DEFAULT '0'
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
        ]],
        columns = {
            { name = 'steam',        definition = '`steam` varchar(50) NOT NULL DEFAULT \'0\'' },
            { name = 'investisseur', definition = '`investisseur` varchar(50) NOT NULL DEFAULT \'0\'' },
        }
    },
    {
        name   = 'players_playtime',
        create = [[
            CREATE TABLE IF NOT EXISTS `players_playtime` (
                `identifier`          varchar(60) NOT NULL PRIMARY KEY,
                `playtime`            int(11)     NOT NULL DEFAULT 0,
                `last_reward_minutes` int(11)     NOT NULL DEFAULT 0,
                `bonus_claimed`       tinyint(1)  NOT NULL DEFAULT 0
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
        ]],
        columns = {
            { name = 'identifier',          definition = '`identifier` varchar(60) NOT NULL' },
            { name = 'playtime',            definition = '`playtime` int(11) NOT NULL DEFAULT 0' },
            { name = 'last_reward_minutes', definition = '`last_reward_minutes` int(11) NOT NULL DEFAULT 0' },
            { name = 'bonus_claimed',       definition = '`bonus_claimed` tinyint(1) NOT NULL DEFAULT 0' },
        }
    },
    {
        name    = 'owned_vehicles',
        create  = nil,
        columns = {
            { name = 'permanent', definition = '`permanent` tinyint(1) NOT NULL DEFAULT 0' },
        }
    },
}, function()
    Info('[Shop] SQL check finished.')
end)
```

### Running code once the database is ready

If you only need to wait for the database without checking any schema:

```lua
SQL.onReady(function()
    print('Database is ready.')
end)
```

## API

| Function | Returns | Description |
| --- | --- | --- |
| `SQL.init(tables, cb)` | - | Verifies and repairs the given tables, then runs `cb`. |
| `SQL.onReady(cb)` | - | Runs `cb` once the database is ready and the queue is empty. |
| `SQL.fetchOne(query, params)` | `table|nil` | Returns the first matching row. |
| `SQL.fetchAll(query, params)` | `table` | Returns all matching rows. |
| `SQL.scalar(query, params)` | `any` | Returns a single value. |
| `SQL.insert(query, params)` | `number` | Runs an insert, returns the insert id. |
| `SQL.update(query, params)` | `number` | Runs an update, returns affected rows. |
| `SQL.execute(query, params)` | `table` | Runs a raw query. |
| `SQL.prepare(query, params)` | `any` | Runs a prepared statement. |

Every function is also available as an export, for example `exports['off-sqlchecker']:fetchAll(query, params)`.

## Logging

The resource exposes global logging helpers used internally, which you can reuse in your own scripts:

- `Debug(...)` - printed only when `Config.Debug` is true.
- `Info(...)` - printed only when `Config.Debug` is true.
- `Warn(...)` - always printed.
- `Error(...)` - always printed.

## License

Open source. Free to use and modify.
