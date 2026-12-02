; # x-term -- a serial terminal on x-lang
;
; ## tests/harness.x -- what the spec harness adds to the dialect
;
; @author [Jon Ruttan](jonruttan@gmail.com)
; @copyright 2026 Jon Ruttan
; @license MIT No Attribution (MIT-0)
;
; The bundle kit's generator writes tests/lib/harness.gen.x: the dialect
; bundle.xon declares, the bundle's lib/ on the import path, then this
; file.  Each spec imports the modules it tests.  A pseudo-terminal stands
; in for the board: x-term opens its slave as the port, and a spec reads
; and writes the master as the board would.

(import x/sys/posix)
(import x/sys/file)
(import x/sys/pty)
(import x/repl/term)

; A new pseudo-terminal: (MASTER . SLAVE-PATH).
(def spec-pty (fn (_) (Pty open)))

(import x/core/doors str-make str->ptr ptr-set!)

; The bytes waiting to be read on FD, until none comes for a tenth of a
; second.
(def spec-take
  (fn (self fd)
    (if (null? (Sys poll (list (pair fd (list (lit in)))) 100)) ()
      (List append (Sys fd-read fd 256) (self fd)))))

; BYTES as a string.
(def spec-text
  (fn (_ bytes)
    (def s (str-make (List length bytes)))
    ((fn (self i l) (unless (null? l) (do (ptr-set! (str->ptr s) i (first l) 1) (self (+ i 1) (rest l))))) 0 bytes)
    s))

; Whether TEXT holds PART.
(def spec-has? (fn (_ text part) (not (null? (Str8 index-of part text)))))

; A run of x-term: a board on one pseudo-terminal, the terminal it is
; drawn on another, a view of 11 x 24 between them, the least the help
; fits in.  (BOARD TERMINAL APP), BOARD and TERMINAL the masters the
; spec plays.  The spec is both ends in one process, so nothing reads the
; terminal while a step draws: a macOS pty holds little, and a draw that
; fills it waits for ever.  A step is taken with spec-step!, which reads
; what it drew.
(import serial/port Serial)
(import term/view view-make)
(import term/app app-resolve! app-make app-step!)

; A step of the run R, waiting up to MS milliseconds: what it drew on the
; terminal, as text.
(def spec-step!
  (fn (_ r ms)
    (app-step! (List ref 2 r) ms)
    (spec-text (spec-take (List ref 1 r)))))

(def spec-run
  (fn (_)
    (def board (spec-pty))
    (def terminal (spec-pty))
    (def port (Serial open (rest board) 9600))
    (def tty (File open (rest terminal) (list (lit rdwr) (lit noctty))))
    (Term raw! tty)
    (app-resolve!)
    (list (first board) (first terminal)
      (app-make tty tty (first port) (view-make 11 24 (list " C-a z for help" () "spec"))))))
