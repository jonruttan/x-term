# The port
# @weight 1

Serial, as x-term opens its port, on a pseudo-terminal: its slave opened
as the port, its master played by the spec as the board.  A
pseudo-terminal takes the settings a serial port does, and keeps the
speed it is given.

## opened

### a port is set to the speed, raw, with no flow control and HUPCL off

```x
(import x/repl/term)
(def pty (spec-pty))
(def port (Serial open (rest pty) 9600))
(def s (Term settings (first port)))
(def r (pair (Serial baud port)
         (List map (fn (_ m) (Term setting s m))
           (list (lit icanon) (lit echo) (lit isig) (lit opost) (lit icrnl) (lit ixon) (lit crtscts) (lit clocal) (lit hupcl)))))
(Serial close port)
(File close (first pty))
r
```
---
    (9600 #f #f #f #f #f #f #f #t #f)

### bytes pass both ways as they are: no carriage return added or taken

```x
(def pty (spec-pty))
(def port (Serial open (rest pty) 115200))
(Sys fd-write (first port) "a\rb\n\x01\x7f")
(def out (spec-take (first pty)))
(Sys fd-write (first pty) "c\r\nd\x03")
(def in (spec-take (first port)))
(Serial close port)
(File close (first pty))
(list out in)
```
---
    ((97 13 98 10 1 127) (99 13 10 100 3))

## closed

### the settings it had are put back, HUPCL off

```x
(import x/repl/term)
(def pty (spec-pty))
(def before (File open (rest pty) (list (lit rdwr) (lit noctty))))
(def was (Term setting (Term settings before) (lit icanon)))
(Serial close (Serial open (rest pty) 9600))
(def s (Term settings before))
(def r (list was (Term setting s (lit icanon)) (Term setting s (lit echo)) (Term setting s (lit hupcl))))
(File close before)
(File close (first pty))
r
```
---
    (#t #t #t #f)

## refused

### a speed that is not a baud, a path that is not a terminal, and one that is not there

```x
(def why (fn (_ path baud) (guard (e (Err text e)) (Serial open path baud) "opened")))
(list (why "/dev/null" 12345) (why "/dev/null" 9600) (why "/no/such/port" 9600))
```
---
    ("/dev/null: no such speed" "/dev/null: not a terminal" "/no/such/port: cannot open")
