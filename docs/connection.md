---
title: Connection
order: 2
---
## Open

Opens a database and creates the file when it does not exist.

- `file` — the path, or `:memory:` for a temporary database that disappears on `Close`.

```p21
temporary := sqlite.Open(":memory:")
temporary.Close()
```

## Conn

An open database.

## Conn.Query

Runs a statement and returns every row.

- `sql` — the statement, with `?` in the place of each value.
- `args` — the values, in order. They are never joined to the SQL, which prevents injection.

```p21
found := conn.Query("SELECT name FROM users WHERE id = ?", [db.Int(1)])
if (len(found.Rows) > 0) { @found.Get(0, "name").Str() }
```

## Conn.Exec

Runs a statement and returns the number of rows changed.

- `sql` — the statement, with `?` in the place of each value.
- `args` — the values, in order.

```p21
changed := conn.Exec("UPDATE users SET name = ? WHERE id = ?", [db.Text("Brigitte"), db.Int(1)])
```

## Conn.LastInsertId

The identifier of the last row inserted.

## Conn.Begin, Conn.Commit, Conn.Rollback

Start, keep and undo a transaction. A connection has one transaction at a time.

```p21
conn.Begin()
_, err := conn.Exec("DELETE FROM users", [])
if (err != null) {
    conn.Rollback()
    error(err)
}
conn.Commit()
```

## Conn.Close

Closes the database.

## Version

The version of SQLite in use.

## Conn.Prepare

Analyses a statement once, to run it many times.

- `sql` — the statement, with `?` in the place of each value.

```p21
insert := conn.Prepare("INSERT INTO users (name) VALUES (?)")
for (name in ["Brigitte", "Nuno"]) { insert.Exec([db.Text(name)]) }
insert.Close()
```

## Stmt

A prepared statement. Close it before the connection.

## Stmt.Query

Runs the statement and returns every row.

- `args` — the values, in order.

## Stmt.Exec

Runs the statement and returns the number of rows changed.

- `args` — the values, in order.

## Stmt.Close

Releases the statement.
