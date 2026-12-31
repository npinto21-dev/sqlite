---
title: Tables from a type
order: 3
---
`db.TableOf(metaof(T))` describes a table from the annotations of a type, and the
functions below use that description. A decimal is stored as text, so SQL compares it
as text. There are no migrations and no keys with several columns.

```p21
use p21.db
use p21.json
use p21@npinto21-dev/sqlite@v0

type User @db.table("users") {
    Id: int @db.primary
    Name: string @require
    Email: string @db.unique
}

func main() {
    conn := sqlite.Open(":memory:")
    users := db.TableOf(metaof(User))
    conn.Create(users)
    id := conn.Insert(users, User{ Name: "Brigitte", Email: "brigitte@example.com" }.toObject())
    brigitte := fromObject(User, conn.Find(users, db.Int(id)))
    @brigitte.Name
    conn.Close()
}
```

## CreateSql

The `CREATE TABLE` statement for a table.

- `t` — the table.

## Conn.Create

Creates the table when it does not exist. It never changes an existing table.

- `t` — the table.

## Conn.Insert

Inserts a row and returns its identifier.

- `t` — the table.
- `v` — the object, from `toObject()` without a naming strategy. An integer primary key of 0 is chosen by SQLite.

## Conn.Update

Updates the row with the primary key of the object. Returns 1, or 0 when there is none.

- `t` — the table.
- `v` — the object, from `toObject()` without a naming strategy.

## Conn.Delete

Deletes the row with this primary key. Returns 1, or 0 when there is none.

- `t` — the table.
- `id` — the primary key.

## Conn.Find

The row with this primary key, or a JSON null when there is none.

- `t` — the table.
- `id` — the primary key.

```p21
found := conn.Find(users, db.Int(7))
if (found.IsNull()) { error("no such user", "notfound") }
user := fromObject(User, found)
```

## Conn.Select

The rows as a JSON array, for `fromObject(T[], ...)`.

- `t` — the table.
- `rest` — the SQL after the table name, such as `WHERE name = ? ORDER BY id`, or an empty text. Never put values in it.
- `args` — the values, in order.

```p21
all := fromObject(User[], conn.Select(users, "WHERE name LIKE ? ORDER BY id", [db.Text("A%")]))
```
