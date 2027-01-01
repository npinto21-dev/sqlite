# Changelog

## 0.2

- 0.2.0:
  - `Tx` runs a function in a transaction, and undoes it after an error or a panic.
  - `Script` runs several statements, and `Migrate` keeps the database in the current form.
  - Errors have the kinds `conflict`, `constraint` and `busy`. They were all `db`: **code that looks for `db` in those cases
    must change**.
  - `Query`, `Exec` and `Prepare` refuse a second statement. It was ignored in silence.
  - Text with a NUL character is read whole. It was cut there.

## 0.1

- First version as a separate package. It was `p21.db` in the standard library.
- 0.1.1: `p21.mod` says that the package needs Pinto21 1.1 or newer.
- 0.1.2: every example in the documentation is complete, with its commands and result. The code is the same.
