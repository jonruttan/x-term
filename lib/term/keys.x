; # x-term -- a serial terminal on x-lang
;
; ## lib/term/keys.x -- the keys typed: to the port, or a command after C-a
;
; @author [Jon Ruttan](jonruttan@gmail.com)
; @copyright 2026 Jon Ruttan
; @license MIT No Attribution (MIT-0)
;
; Every byte typed goes to the port but C-a, which takes the next as a
; command, with minicom's letters: x or q leaves, f sends a break, z shows
; the commands.
; C-a twice sends one C-a.  Any other key after C-a is dropped.  While the
; help is shown, the next key closes it: a command's letter then runs it,
; C-a waits for one, and any other key is dropped.
;
; The cursor keys are what the terminal sends, ESC [ A to D; when the
; board's program has asked for its cursor keys as SS3 (?1), they go as
; ESC O A to D, as a VT102 sends them.
(module term/keys)

(def keys-prefix 1)

; The commands, each (BYTE NAME), lower and upper case alike.
(def %commands
  (list (pair 120 (lit quit)) (pair 88 (lit quit)) (pair 113 (lit quit)) (pair 81 (lit quit))
        (pair 102 (lit break)) (pair 70 (lit break))
        (pair 122 (lit help)) (pair 90 (lit help))))

; The command after C-a for BYTE, or nil.
(def keys-command
  (fn (_ byte) ((fn (_ r) (if (null? r) () (rest r))) (List find (fn (_ c) (= (first c) byte)) %commands))))

; OUT, newest first, with the bytes SEND (newest first) as one send action.
(def %flush (fn (_ out send) (if (null? send) out (pair (pair (lit send) (List reverse send)) out))))

; OUT with the command NAME run, and the state that follows: (STATE . OUT).
(def %run
  (fn (_ name out)
    (match
      ((null? name) (pair 0 out))
      ((eq? name (lit help)) (pair 2 (pair (pair (lit command) name) out)))
      (#t (pair 0 (pair (pair (lit command) name) out))))))

; BYTES typed, read from state STATE (0 none, 1 after C-a, 2 the help
; shown): (STATE . ACTIONS), each action (send . BYTES) or (command . NAME),
; in the order typed.  Bytes to send in a row come as one action.
(def keys-read
  (fn (_ state bytes)
    (def go
      (fn (self state bytes out send)
        (match
          ((null? bytes) (pair state (List reverse (%flush out send))))
          ((= state 0)
            (if (= (first bytes) keys-prefix) (self 1 (rest bytes) out send)
              (self 0 (rest bytes) out (pair (first bytes) send))))
          ((= (first bytes) keys-prefix)
            (if (= state 1) (self 0 (rest bytes) out (pair keys-prefix send))
              (self 1 (rest bytes) (pair (pair (lit command) (lit close)) (%flush out send)) ())))
          (#t
            ((fn (_ next) (self (first next) (rest bytes) (rest next) ()))
             (%run (keys-command (first bytes))
               ((fn (_ out) (if (= state 2) (pair (pair (lit command) (lit close)) out) out)) (%flush out send))))))))
    (go state bytes () ())))

; BYTES with each ESC [ A to D as ESC O A to D.
(def keys-cursor
  (fn (self bytes)
    (match
      ((null? bytes) ())
      ((if (= (first bytes) 27)
         (if (pair? (rest bytes))
           (if (= (first (rest bytes)) 91)
             (if (pair? (rest (rest bytes)))
               ((fn (_ b) (if (>= b 65) (<= b 68) #f)) (first (rest (rest bytes))))
               #f)
             #f)
           #f)
         #f)
        (pair 27 (pair 79 (pair (first (rest (rest bytes))) (self (rest (rest (rest bytes))))))))
      (#t (pair (first bytes) (self (rest bytes)))))))

(provide term/keys keys-read keys-command keys-cursor keys-prefix)
