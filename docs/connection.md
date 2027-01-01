---
title: Connection
order: 2
---
## Open

Opens a database and creates the file when it does not exist.

- `file` — the path, or `:memory:` for a temporary database that disappears on `Close`.

### Example: A file that keeps the data

The second time, the visit of the first is still there.

```p21
use p21.db
use p21@npinto21-dev/sqlite@v0

func main() {
    conn := sqlite.Open("visits.db")
    conn.Exec("CREATE TABLE IF NOT EXISTS visits (at TEXT)", [])
    conn.Exec("INSERT INTO visits VALUES (datetime('now'))", [])
    @"visit number %1", conn.Query("SELECT count(*) FROM visits", []).Rows[0][0].Int()
    conn.Close()
}
```

```sh
p21c run main.p21
p21c run main.p21
```

```output
visit number 1
visit number 2
```

## Conn

An open database.

### Example: A function that receives the database

Open it once, in `main`, and give it to the functions that need it.

```p21
use p21.db
use p21@npinto21-dev/sqlite@v0

func count(conn: sqlite.Conn) : int {
    return conn.Query("SELECT count(*) FROM users", []).Rows[0][0].Int()
}

func main() {
    conn := sqlite.Open(":memory:")
    conn.Exec("CREATE TABLE users (id INTEGER PRIMARY KEY, name TEXT NOT NULL)", [])
    conn.Exec("INSERT INTO users (name) VALUES ('Brigitte'), ('Nuno')", [])
    @count(conn)
    conn.Close()
}
```

```output
2
```

## Conn.Query

Runs a statement and returns every row.

- `sql` — the statement, with `?` in the place of each value.
- `args` — the values, in order. They are never joined to the SQL, which prevents injection.

### Example: Finding by name, safely

The second name tries to change the query. It is only a name that nobody has.

```p21
use p21.db
use p21@npinto21-dev/sqlite@v0

func find(conn: sqlite.Conn, name: string) : string {
    r := conn.Query("SELECT id, name FROM users WHERE name = ?", [db.Text(name)])
    if (len(r.Rows) == 0) { return "nobody" }
    return $"%1 is number %2", r.Get(0, "name").Str(), r.Get(0, "id").Int()
}

func main() {
    conn := sqlite.Open(":memory:")
    conn.Exec("CREATE TABLE users (id INTEGER PRIMARY KEY, name TEXT NOT NULL)", [])
    conn.Exec("INSERT INTO users (name) VALUES ('Brigitte')", [])
    @find(conn, "Brigitte")
    @find(conn, "x' OR '1'='1")
    conn.Close()
}
```

```output
Brigitte is number 1
nobody
```

## Conn.Exec

Runs a statement and returns the number of rows changed.

- `sql` — the statement, with `?` in the place of each value.
- `args` — the values, in order.

### Example: Knowing if something changed

Zero rows is not an error: nobody had that identifier.

```p21
use p21.db
use p21@npinto21-dev/sqlite@v0

func main() {
    conn := sqlite.Open(":memory:")
    conn.Exec("CREATE TABLE users (id INTEGER PRIMARY KEY, name TEXT NOT NULL)", [])
    conn.Exec("INSERT INTO users (name) VALUES ('Nuno')", [])
    for (id in [1, 9]) {
        changed := conn.Exec("UPDATE users SET name = ? WHERE id = ?", [db.Text("Paulo"), db.Int(id)])
        @"id %id: %changed changed"
    }
    conn.Close()
}
```

```output
id 1: 1 changed
id 9: 0 changed
```

## Conn.LastInsertId

The identifier of the last row inserted.

### Example: The number given to a new row

Ask right after the `INSERT`, on the same connection.

```p21
use p21.db
use p21@npinto21-dev/sqlite@v0

func main() {
    conn := sqlite.Open(":memory:")
    conn.Exec("CREATE TABLE users (id INTEGER PRIMARY KEY, name TEXT NOT NULL)", [])
    for (name in ["Brigitte", "Nuno"]) {
        conn.Exec("INSERT INTO users (name) VALUES (?)", [db.Text(name)])
        @"%name is number %1", conn.LastInsertId()
    }
    conn.Close()
}
```

```output
Brigitte is number 1
Nuno is number 2
```

## Conn.Begin, Conn.Commit, Conn.Rollback

Start, keep and undo a transaction. A connection has one transaction at a time.

[Conn.Tx](#conntx) does the three, also when something goes wrong. Use these only when it does not serve.

### Example: Moving money, or nothing at all

The account 2 does not accept more than 100. When it refuses, the money goes back to the account 1.

```p21
use p21.db
use p21@npinto21-dev/sqlite@v0

func move(conn: sqlite.Conn, amount: int) {
    conn.Begin()
    conn.Exec("UPDATE accounts SET balance = balance - ? WHERE id = 1", [db.Int(amount)])
    _, err := conn.Exec("UPDATE accounts SET balance = balance + ? WHERE id = 2", [db.Int(amount)])
    if (err != null) {
        conn.Rollback()
        error(err)
    }
    conn.Commit()
}

func show(conn: sqlite.Conn) {
    for (row in conn.Query("SELECT id, balance FROM accounts", []).Rows) { @"account %1: %2", row[0].Int(), row[1].Int() }
}

func main() {
    conn := sqlite.Open(":memory:")
    conn.Exec("CREATE TABLE accounts (id INTEGER PRIMARY KEY, balance INTEGER CHECK (balance <= 100))", [])
    conn.Exec("INSERT INTO accounts VALUES (1, 90), (2, 50)", [])
    move(conn, 20)
    show(conn)
    _, err := move(conn, 60)
    @err.message
    show(conn)
    conn.Close()
}
```

```output
account 1: 70
account 2: 70
step: CHECK constraint failed: balance <= 100
account 1: 70
account 2: 70
```

## Conn.Tx

Runs a function in a transaction: keeps the changes when it ends, and undoes them all when it gives an error or ends in a
[panic](https://lang.pinto21.dev/doc/language/errors#panics). The error comes back to who called, and the panic goes on.

It takes the right to write at the start, so it fails at once, with the kind `busy`, if another program is writing.

- `f` — what to do. Inside it, do not wait for the network or for another task: while it waits, the changes of other tasks in
  the same connection would enter this transaction.

### Example: An order that is all or nothing

The second order asks for a product twice, which the table does not accept. Nothing of it stays.

```p21
use p21.db
use p21@npinto21-dev/sqlite@v0

func order(conn: sqlite.Conn, number: int, products: string[]) {
    _, err := conn.Tx(func() {
        for (product in products) {
            _, refused := conn.Exec("INSERT INTO lines VALUES (?, ?)", [db.Int(number), db.Text(product)])
            if (refused != null) { error(refused) }
        }
    })
    if (err != null) { error(err) }
}

func main() {
    conn := sqlite.Open(":memory:")
    conn.Exec("CREATE TABLE lines (number INTEGER, product TEXT, UNIQUE (number, product))", [])
    order(conn, 1, ["pen", "paper"])
    _, err := order(conn, 2, ["ink", "pen", "pen"])
    @err.kind
    @conn.Query("SELECT count(*) FROM lines", []).Rows[0][0].Int()
    conn.Close()
}
```

```output
conflict
2
```

## Conn.Script

Runs several statements, separated by semicolons. The other functions accept only one.

- `sql` — the statements. They have no parameters: never put in it a value that came from outside.

When one fails, the ones before it stay. To undo them too, call it inside [Conn.Tx](#conntx).

```p21
use p21@npinto21-dev/sqlite@v0

func main() {
    conn := sqlite.Open(":memory:")
    conn.Script("CREATE TABLE a (x INT); CREATE TABLE b (x INT);")
    @conn.Query("SELECT count(*) FROM sqlite_master", []).Rows[0][0].Int()
    conn.Close()
}
```

```output
2
```

## Conn.Close

Closes the database.

### Example: Closing whatever happens

`defer` closes the database when the function ends, also after an error.

```p21
use p21.db
use p21@npinto21-dev/sqlite@v0

func total(file: string) : int {
    conn := sqlite.Open(file)
    defer conn.Close()
    r, err := conn.Query("SELECT count(*) FROM missing", [])
    if (err != null) { error(err) }
    return r.Rows[0][0].Int()
}

func main() {
    _, err := total(":memory:")
    @err
}
```

```output
db: prepare: no such table: missing
```

## Version

The version of SQLite in use.

### Example: Checking for a recent SQLite

`RETURNING` only exists since the version 3.35.

```p21
use p21.str
use p21@npinto21-dev/sqlite@v0

func main() {
    parts := str.Split(sqlite.Version(), ".")
    @str.ToInt(parts[0]) == 3 and str.ToInt(parts[1]) >= 35
}
```

```output
true
```

## Conn.Prepare

Analyses a statement once, to run it many times.

- `sql` — the statement, with `?` in the place of each value.

### Example: Many rows, one statement

Inside a transaction it is much faster, because the file is written only once.

```p21
use p21.db
use p21@npinto21-dev/sqlite@v0

func main() {
    conn := sqlite.Open(":memory:")
    conn.Exec("CREATE TABLE users (id INTEGER PRIMARY KEY, name TEXT NOT NULL)", [])
    conn.Begin()
    insert := conn.Prepare("INSERT INTO users (name) VALUES (?)")
    for (i := 1; i <= 1000; i++) { insert.Exec([db.Text($"user %i")]) }
    insert.Close()
    conn.Commit()
    @conn.Query("SELECT count(*) FROM users", []).Rows[0][0].Int()
    conn.Close()
}
```

```output
1000
```

## Stmt

A prepared statement. Close it before the connection.

### Example: Closing before the connection

`defer` runs from the last to the first, so the order is right.

```p21
use p21.db
use p21@npinto21-dev/sqlite@v0

func main() {
    conn := sqlite.Open(":memory:")
    conn.Exec("CREATE TABLE users (id INTEGER PRIMARY KEY, name TEXT NOT NULL)", [])
    defer conn.Close()
    find := conn.Prepare("SELECT name FROM users WHERE id = ?")
    defer find.Close()
    @len(find.Query([db.Int(1)]).Rows)
}
```

```output
0
```

## Stmt.Query

Runs the statement and returns every row.

- `args` — the values, in order.

### Example: The same question for several values

The statement is read by SQLite only once.

```p21
use p21.db
use p21@npinto21-dev/sqlite@v0

func main() {
    conn := sqlite.Open(":memory:")
    conn.Exec("CREATE TABLE users (id INTEGER PRIMARY KEY, name TEXT NOT NULL)", [])
    conn.Exec("INSERT INTO users (name) VALUES ('Brigitte'), ('Nuno'), ('Manuel')", [])
    find := conn.Prepare("SELECT name FROM users WHERE id = ?")
    for (id in [1, 3]) { @find.Query([db.Int(id)]).Rows[0][0].Str() }
    find.Close()
    conn.Close()
}
```

```output
Brigitte
Manuel
```

## Stmt.Exec

Runs the statement and returns the number of rows changed.

- `args` — the values, in order.

### Example: Changing several rows

Each call gives how many rows changed.

```p21
use p21.db
use p21@npinto21-dev/sqlite@v0

func main() {
    conn := sqlite.Open(":memory:")
    conn.Exec("CREATE TABLE users (id INTEGER PRIMARY KEY, name TEXT NOT NULL)", [])
    conn.Exec("INSERT INTO users (name) VALUES ('Brigitte'), ('Nuno')", [])
    remove := conn.Prepare("DELETE FROM users WHERE name = ?")
    for (name in ["Nuno", "Vicente"]) { @"%name: %1", remove.Exec([db.Text(name)]) }
    remove.Close()
    conn.Close()
}
```

```output
Nuno: 1
Vicente: 0
```

## Stmt.Close

Releases the statement.

### Example: Releasing a statement

After this, the statement cannot be used.

```p21
use p21.db
use p21@npinto21-dev/sqlite@v0

func main() {
    conn := sqlite.Open(":memory:")
    conn.Exec("CREATE TABLE users (id INTEGER PRIMARY KEY, name TEXT NOT NULL)", [])
    names := conn.Prepare("SELECT name FROM users")
    @len(names.Query([]).Rows)
    names.Close()
    conn.Close()
}
```

```output
0
```

## Migration

One step in the history of a database.

- `Name` — to recognise it in errors and in the table `schema_migration`.
- `Sql` — what it does. It can have several statements.

## Conn.Migrate

Brings the database to the current form. Runs the steps that it does not have yet, and gives how many they were.

- `steps` — all of them, from the first ever. Add new ones at the end, and never change one that was already used.

They run in one transaction: if one fails, the database stays as it was. What was done is in the table `schema_migration`. It
gives an error of the kind `migration` when a step fails, when an old one was changed, and when the database has more steps than
the program, which happens with an old version of the program.

### Example: A column that came later

The second call is the next version of the program, with one more step.

```p21
use p21@npinto21-dev/sqlite@v0

func main() {
    conn := sqlite.Open(":memory:")
    steps := [sqlite.Migration{ Name: "users", Sql: "CREATE TABLE users (id INTEGER PRIMARY KEY, name TEXT NOT NULL)" }]
    @conn.Migrate(steps)
    steps.push(sqlite.Migration{ Name: "email", Sql: "ALTER TABLE users ADD COLUMN email TEXT" })
    @conn.Migrate(steps)
    @conn.Migrate(steps)
    steps[0].Sql = "CREATE TABLE people (id INTEGER PRIMARY KEY)"
    _, err := conn.Migrate(steps)
    @err.message
    conn.Close()
}
```

```output
1
1
0
the migration "users" was changed after it was applied
```

## Errors

The kind of an error says what to do about it:

| Kind | Means |
|---|---|
| `conflict` | the value already exists, in a primary key or `UNIQUE` |
| `constraint` | another rule refused it: `NOT NULL`, `CHECK`, a foreign key |
| `busy` | another program is writing. `PRAGMA busy_timeout` says how long to wait before it |
| `migration` | the database and the steps do not agree |
| `db` | anything else, such as a mistake in the SQL |

The messages have names of tables and columns. Write your own for who uses the program.
