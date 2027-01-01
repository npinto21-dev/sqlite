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

```output
Brigitte
```

## CreateSql

The `CREATE TABLE` statement for a table.

- `t` — the table.

### Example: Seeing the SQL of a table

Useful to keep it in a file, or to compare it with the database.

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
    @sqlite.CreateSql(db.TableOf(metaof(User)))
}
```

```output
CREATE TABLE IF NOT EXISTS "users" ("id" INTEGER PRIMARY KEY, "name" TEXT NOT NULL, "email" TEXT UNIQUE)
```

## Conn.Create

Creates the table when it does not exist. It never changes an existing table.

- `t` — the table.

### Example: Calling it at every start

The second time does nothing, and the data stays.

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
    conn.Insert(users, User{ Name: "Nuno", Email: "nuno@example.com" }.toObject())
    conn.Create(users)
    @len(conn.Select(users, "", []).Items)
    conn.Close()
}
```

```output
1
```

## Conn.Insert

Inserts a row and returns its identifier.

- `t` — the table.
- `v` — the object, from `toObject()` without a naming strategy. An integer primary key of 0 is chosen by SQLite.

### Example: Two users with the same email

`@db.unique` makes the second one fail.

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
    @conn.Insert(users, User{ Name: "Brigitte", Email: "b@example.com" }.toObject())
    _, err := conn.Insert(users, User{ Name: "Paulo", Email: "b@example.com" }.toObject())
    @err
    conn.Close()
}
```

```output
1
conflict: step: UNIQUE constraint failed: users.email
```

## Conn.Update

Updates the row with the primary key of the object. Returns 1, or 0 when there is none.

- `t` — the table.
- `v` — the object, from `toObject()` without a naming strategy.

### Example: Changing the name of a user

Read, change and write back.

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
    id := conn.Insert(users, User{ Name: "Nuno", Email: "nuno@example.com" }.toObject())

    user := fromObject(User, conn.Find(users, db.Int(id)))
    user.Name = "Guilherme"
    @conn.Update(users, user.toObject())
    @conn.Find(users, db.Int(id)).Get("Name").Str()
    conn.Close()
}
```

```output
1
Guilherme
```

## Conn.Delete

Deletes the row with this primary key. Returns 1, or 0 when there is none.

- `t` — the table.
- `id` — the primary key.

### Example: Removing twice

The second time there is nothing to remove.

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
    id := conn.Insert(users, User{ Name: "Nuno", Email: "nuno@example.com" }.toObject())
    @conn.Delete(users, db.Int(id))
    @conn.Delete(users, db.Int(id))
    conn.Close()
}
```

```output
1
0
```

## Conn.Find

The row with this primary key, or a JSON null when there is none.

- `t` — the table.
- `id` — the primary key.

### Example: A user that may not exist

Check for null before turning it into the type.

```p21
use p21.db
use p21.json
use p21@npinto21-dev/sqlite@v0

type User @db.table("users") {
    Id: int @db.primary
    Name: string @require
    Email: string @db.unique
}

func greet(conn: sqlite.Conn, users: db.Table, id: int) {
    found := conn.Find(users, db.Int(id))
    if (found.IsNull()) {
        @"no user %id"
        return
    }
    user := fromObject(User, found)
    @"hello, %user.Name"
}

func main() {
    conn := sqlite.Open(":memory:")
    users := db.TableOf(metaof(User))
    conn.Create(users)
    conn.Insert(users, User{ Name: "Brigitte", Email: "b@example.com" }.toObject())
    greet(conn, users, 1)
    greet(conn, users, 7)
    conn.Close()
}
```

```output
hello, Brigitte
no user 7
```

## Conn.Select

The rows as a JSON array, for `fromObject(T[], ...)`.

- `t` — the table.
- `rest` — the SQL after the table name, such as `WHERE name = ? ORDER BY id`, or an empty text. Never put values in it.
- `args` — the values, in order.

### Example: The users with a certain letter

The result becomes an array of the type.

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
    for (name in ["Vicente", "Paulo", "Brigitte", "Nuno"]) {
        conn.Insert(users, User{ Name: name, Email: name + "@example.com" }.toObject())
    }
    found := fromObject(User[], conn.Select(users, "WHERE name LIKE ? ORDER BY name", [db.Text("%i%")]))
    for (user in found) { @"%user.Id %user.Name" }
    conn.Close()
}
```

```output
3 Brigitte
1 Vicente
```
