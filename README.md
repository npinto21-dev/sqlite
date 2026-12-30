# sqlite

SQLite for Pinto21: bound parameters, transactions, prepared statements and tables
described by a type.

```p21
use p21.db
use p21@npinto21-dev/sqlite@v0

func main() {
    conn := sqlite.Open("shop.db")
    conn.Exec("CREATE TABLE IF NOT EXISTS items (name TEXT)", [])
    conn.Exec("INSERT INTO items VALUES (?)", [db.Text("pen")])
    @conn.Query("SELECT count(*) FROM items", []).Rows[0][0].Int()
    conn.Close()
}
```

`p21c mod tidy .` downloads the package and pins its version. It uses the SQLite
library of the system: included in macOS; in Debian, `libsqlite3-dev` to build and
`libsqlite3-0` to run.

- [Getting started](docs/index.md)
- [Full reference](docs/reference.md)
- [Changelog](CHANGELOG.md)

`tests/run.sh` runs the tests.
