---
title: Getting started
order: 1
---
`sqlite` opens SQLite databases. Values, results and table descriptions come from
`p21.db`, in the standard library, and are the same for every database package.

Add the import, then run `p21c mod tidy .` to download the package and pin its
version in `p21.lock`. SQLite itself is the library of the system: included in macOS;
in Debian, `libsqlite3-dev` to build and `libsqlite3-0` to run.

```p21
use p21.db
use p21@npinto21-dev/sqlite@v0

func main() {
    conn := sqlite.Open("shop.db")
    conn.Exec("CREATE TABLE IF NOT EXISTS items (id INTEGER PRIMARY KEY, name TEXT)", [])
    conn.Exec("INSERT INTO items (name) VALUES (?)", [db.Text("pen")])
    for (row in conn.Query("SELECT id, name FROM items", []).Rows) { @"%1 %2", row[0].Int(), row[1].Str() }
    conn.Close()
}
```

Errors have the kind `db` and the message of SQLite.

Every call blocks the whole program until SQLite answers. That suits tools, tests and
local data; a service with many simultaneous requests is better served by a database
server.

## Code that works with any database

`sqlite.Conn` satisfies the interface `db.Conn`. A function that receives `db.Conn`
does not depend on this package. The SQL still has to suit both databases: SQLite
writes parameters as `?`, PostgreSQL as `$1`.

```p21
use p21.db

func count(c: db.Conn) : int { return c.Query("SELECT count(*) FROM items", []).Rows[0][0].Int() }
```
