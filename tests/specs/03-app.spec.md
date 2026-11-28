# The loop
# @weight 1

term/app a step at a time, between two pseudo-terminals: one plays the
board on the port, the other the terminal x-term is drawn on.  spec-run
answers (BOARD TERMINAL APP), the two masters and the app.

## the board

### what the board sends is read into its screen

```x
(import term/app app-step! app-view)
(import term/view view-row)
(def r (spec-run))
(def a (List ref 2 r))
(Sys fd-write (first r) "hello\r\nworld")
(app-step! a 500)
(list (Str8 trim-right (view-row (app-view a) 0)) (Str8 trim-right (view-row (app-view a) 1)))
```
---
    ("hello" "world")

### a draw writes the board's rows and the status line, on the last row

```x
(import term/app app-step!)
(def r (spec-run))
(Sys fd-write (first r) "ready")
(app-step! (List ref 2 r) 500)
(def out (spec-text (spec-take (List ref 1 r))))
(list (spec-has? out "ready") (spec-has? out "\x1b[24;1H") (spec-has? out " C-a z for help | spec"))
```
---
    (#t #t #t)

### the run stops when the board's end closes

```x
(import x/sys/file)
(import term/app app-step! app-stopped)
(def r (spec-run))
(File close (first r))
(app-step! (List ref 2 r) 500)
(app-stopped (List ref 2 r))
```
---
    "port closed"

## the keys

### what is typed goes to the board

```x
(import term/app app-step!)
(def r (spec-run))
(Sys fd-write (List ref 1 r) "ls\r")
(app-step! (List ref 2 r) 500)
(spec-take (first r))
```
---
    (108 115 13)

### C-a x stops the run

```x
(import term/app app-step! app-stopped)
(def r (spec-run))
(Sys fd-write (List ref 1 r) "\x01x")
(app-step! (List ref 2 r) 500)
(app-stopped (List ref 2 r))
```
---
    "quit"

### C-a z shows the help, and the next key closes it

```x
(import term/app app-step! app-view)
(import term/view view-help?)
(def r (spec-run))
(def a (List ref 2 r))
(Sys fd-write (List ref 1 r) "\x01z")
(app-step! a 500)
(def shown (view-help? (app-view a)))
(def out (spec-text (spec-take (List ref 1 r))))
(Sys fd-write (List ref 1 r) " ")
(app-step! a 500)
(list shown (spec-has? out "leave x-term") (view-help? (app-view a)) (spec-take (first r)))
```
---
    (#t #t #f ())

### the cursor keys go as SS3 once the board's program asks for them

```x
(import term/app app-step!)
(def r (spec-run))
(def a (List ref 2 r))
(Sys fd-write (List ref 1 r) "\x1b[A")
(app-step! a 500)
(def before (spec-take (first r)))
(Sys fd-write (first r) "\x1b[?1h")
(app-step! a 500)
(Sys fd-write (List ref 1 r) "\x1b[A")
(app-step! a 500)
(list before (spec-take (first r)))
```
---
    ((27 91 65) (27 79 65))
