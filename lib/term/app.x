; # x-term -- a serial terminal on x-lang
;
; ## lib/term/app.x -- the loop: the keys to the port, the port to the screen
;
; @author [Jon Ruttan](jonruttan@gmail.com)
; @copyright 2026 Jon Ruttan
; @license MIT No Attribution (MIT-0)
;
; A step waits for the keys or the port, up to a timeout.  What the port
; sends is read into the view; what is typed goes through term/keys, to
; the port or as a command.  Then the view draws what changed.  A step
; that finds the port or the keys at an end stops the run, as does C-a x.
;
; An app is a vector: 0 the keys' descriptor, 1 the descriptor drawn on,
; 2 the port's, 3 the view, 4 the keys' state, 5 the read buffer, 6 why
; the run stopped, nil while it runs, 7 the steps since the heap was
; collected.
(module term/app)

(import x/type/vector)
(import x/sys/posix)
(import x/sys/gc)
(import x/core/doors str-make str->ptr ptr->int int->ptr ptr-set! ptr-call ffi-dlopen ffi-dlsym)
(import serial/port Serial)
(import term/keys keys-read keys-cursor)
(import term/view view-resolve! view-help! view-close! view-help? view-feed! view-cursor-keys? view-draw!)

(def %BUFFER 4096)

; libc's read and write, looked up as a run starts: a handle is a fact of
; the process.
(def %c-read ()) (def %c-write ())
(def app-resolve!
  (fn (_)
    (def lib (ffi-dlopen () 1))
    (set! %c-read (ffi-dlsym lib "read"))
    (set! %c-write (ffi-dlsym lib "write"))
    (view-resolve!)))

; A count libc answers as an int, which comes back unsigned.
(def %int (fn (_ r) (if (> r 2147483647) (- r 4294967296) r)))

(def app-help
  (list "C-a, then:" "" "x q  leave x-term" "f    send a break" "z    this help" "C-a  send C-a" ""
        "Any key closes this."))

; An app reading keys on IN, drawing on OUT, its board on the port PORT,
; shown in VIEW.
(def app-make
  (fn (_ in out port view)
    (def a (Vector make 8 ()))
    (Vector set! 0 in a) (Vector set! 1 out a) (Vector set! 2 port a) (Vector set! 3 view a)
    (Vector set! 4 0 a) (Vector set! 5 (str-make (+ %BUFFER 1)) a) (Vector set! 7 0 a)
    a))

(def app-view (fn (_ a) (Vector ref 3 a)))
(def app-stopped (fn (_ a) (Vector ref 6 a)))
(def %stop! (fn (_ a why) (Vector set! 6 why a) a))

; BYTES written to the port, all of them.
(def %send!
  (fn (_ a bytes)
    (def n (List length bytes))
    (def s (str-make (+ n 1)))
    (def p (str->ptr s))
    ((fn (self i l) (unless (null? l) (do (ptr-set! p i (first l) 1) (self (+ i 1) (rest l))))) 0 bytes)
    ((fn (self at)
       (when (< at n)
         ((fn (_ k) (if (< k 1) (%stop! a "port closed") (self (+ at k))))
          (%int (ptr-call %c-write (Vector ref 2 a) (int->ptr (+ (ptr->int p) at)) (- n at))))))
     0)))

; What the port has sent, read into the view.
(def %hear!
  (fn (_ a)
    (def buf (Vector ref 5 a))
    (def n (%int (ptr-call %c-read (Vector ref 2 a) (str->ptr buf) %BUFFER)))
    (if (< n 1) (%stop! a "port closed")
      (view-feed! (app-view a) (ptr->int (str->ptr buf)) n))))

(def %act!
  (fn (_ a action)
    (def what (rest action))
    (match
      ((eq? (first action) (lit send))
        (%send! a (if (view-cursor-keys? (app-view a)) (keys-cursor what) what)))
      ((eq? what (lit quit)) (%stop! a "quit"))
      ; The port is a descriptor here; Serial takes it as (FD . SAVED).
      ((eq? what (lit break)) (do (Serial break! (pair (Vector ref 2 a) ())) a))
      ((eq? what (lit help)) (view-help! (app-view a) app-help))
      ((eq? what (lit close)) (view-close! (app-view a)))
      (#t a))))

; What has been typed, to the port or as commands.
(def %type!
  (fn (_ a)
    (def bytes (Sys fd-read (Vector ref 0 a) 256))
    (if (null? bytes) (%stop! a "terminal closed")
      ((fn (_ r)
         (Vector set! 4 (first r) a)
         (List for-each (fn (_ act) (when (null? (app-stopped a)) (%act! a act))) (rest r)))
       (keys-read (Vector ref 4 a) bytes)))))

(def %ready? (fn (_ ready fd) (not (null? (List find (fn (_ r) (= (first r) fd)) ready)))))

; One step, waiting up to TIMEOUT milliseconds: answers whether anything
; came.  The heap is collected every 64 steps that do: x collects only when
; asked.
(def app-step!
  (fn (_ a timeout)
    (def ready (Sys poll (list (pair (Vector ref 0 a) (list (lit in))) (pair (Vector ref 2 a) (list (lit in)))) timeout))
    (if (null? ready) #f
      (do (when (%ready? ready (Vector ref 2 a)) (%hear! a))
          (when (if (null? (app-stopped a)) (%ready? ready (Vector ref 0 a)) #f) (%type! a))
          (view-draw! (app-view a) (Vector ref 1 a))
          (Vector set! 7 (+ 1 (Vector ref 7 a)) a)
          (when (< 63 (Vector ref 7 a)) (do (Heap collect) (Vector set! 7 0 a)))
          #t))))

(provide term/app app-resolve! app-make app-view app-stopped app-step! app-help)
