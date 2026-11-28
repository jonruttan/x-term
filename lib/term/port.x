; # x-term -- a serial terminal on x-lang
;
; ## lib/term/port.x -- the serial port: opened, set, and given back
;
; @author [Jon Ruttan](jonruttan@gmail.com)
; @copyright 2026 Jon Ruttan
; @license MIT No Attribution (MIT-0)
;
; A port is opened read-write, not as this process's controlling
; terminal, and without waiting for a carrier.  It is then set to the
; speed both ways, 8 data bits, no parity and one stop bit, with no flow
; control, the modem lines ignored, and every byte passed through as it
; is in both directions.  Reads then wait again: the loop polls before it
; reads.
;
; The settings it had are kept, and put back when it is closed, all but
; HUPCL, which stays off: closing the port leaves DTR as it is, so leaving
; x-term never resets a board wired to DTR.  Opening it raises DTR and RTS,
; as the kernel does for every open.
(module term/port)

(import x/sys/file)
(import x/sys/posix)
(import x/repl/term)

; The modes a port is set to at BAUD, by Term's names.
(def port-modes
  (fn (_ baud)
    (list (pair (lit ispeed) baud) (pair (lit ospeed) baud)
      (pair (lit cs8) #t) (pair (lit parenb) #f) (pair (lit cstopb) #f) (pair (lit crtscts) #f)
      (pair (lit clocal) #t) (pair (lit cread) #t) (pair (lit hupcl) #f)
      (pair (lit ignbrk) #f) (pair (lit brkint) #f) (pair (lit parmrk) #f) (pair (lit istrip) #f)
      (pair (lit inlcr) #f) (pair (lit igncr) #f) (pair (lit icrnl) #f)
      (pair (lit ixon) #f) (pair (lit ixoff) #f) (pair (lit ixany) #f)
      (pair (lit opost) #f)
      (pair (lit echo) #f) (pair (lit echonl) #f) (pair (lit icanon) #f) (pair (lit isig) #f) (pair (lit iexten) #f)
      (pair (lit vmin) 1) (pair (lit vtime) 0))))

; Whether BAUD is a speed a port can be set to: one Linux has a B-code
; for, and not 0, which hangs the line up.
(def port-baud? (fn (_ baud) (if (< 0 baud) (List any? (fn (_ b) (= b baud)) (Term bauds)) #f)))

(def %refuse (fn (_ path text) (Err raise (lit io) (Str8 append path ": " text) ())))

; The port at PATH opened and set to BAUD: (FD . SAVED), SAVED the
; settings it had.  Raises an io Err naming the path when it cannot be
; opened, is not a terminal, or will not take the settings.
(def port-open
  (fn (_ path baud)
    (unless (port-baud? baud) (%refuse path "no such speed"))
    (def fd (File open path (list (lit rdwr) (lit noctty) (lit nonblock))))
    (when (< fd 0) (%refuse path "cannot open"))
    (def saved (Term settings fd))
    (when (null? saved) (do (File close fd) (%refuse path "not a terminal")))
    (unless (Term modes! fd (port-modes baud)) (do (File close fd) (%refuse path "settings refused")))
    (Sys nonblock! fd #f)
    (pair fd saved)))

; The port given back: its settings as they were, HUPCL off, then closed.
(def port-close
  (fn (_ port)
    (def fd (first port))
    (Term setting! (rest port) (lit hupcl) #f)
    (Term apply! fd (rest port))
    (File close fd)))

; The port's speed now, in baud.
(def port-baud (fn (_ port) (Term setting (Term settings (first port)) (lit ospeed))))

(provide term/port port-open port-close port-modes port-baud? port-baud)
