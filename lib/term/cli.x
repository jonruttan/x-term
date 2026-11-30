; # x-term -- a serial terminal on x-lang
;
; ## lib/term/cli.x -- the command line, and the terminal
;
; @author [Jon Ruttan](jonruttan@gmail.com)
; @copyright 2026 Jon Ruttan
; @license MIT No Attribution (MIT-0)
;
;   x -l term -- [-b BAUD] [-8] [-D DEVICE | DEVICE]
;
; minicom's command line as it is used for a board: -b the speed, -D the
; device, -8 taken and changing nothing, since every byte passes as it is.
; The device may be the operand instead.  x-term takes the terminal: raw,
; with no signal keys, so C-c goes to the board, on the alternate screen,
; given back as it was on the way out.  The size is asked again whenever
; nothing comes for a quarter of a second.
(module term/cli)

(import x/sys/posix)
(import x/sys/opts)
(import x/repl/term)
(import term/num term-num term-int)
(import term/port port-open port-close port-baud?)
(import term/view view-make view-size! view-rows view-cols view-draw!)
(import term/app app-resolve! app-make app-step! app-stopped)

(def term-version "0.1.0")

(def term-options
  (Opts declare "x -l term --" "[OPTIONS] [DEVICE]"
    "A serial terminal: the board on DEVICE, 8 data bits, no parity, one stop bit, no flow control.\nIn x-term, C-a z shows the commands and C-a x leaves."
    (list (Opts arg "-b" "--baudrate" "BAUD" "The speed (default 9600)")
          (Opts arg "-D" "--device" "DEVICE" "The serial port")
          (Opts flag "-8" "--8bit" "Every byte passes as it is (always so)")
          (Opts flag "-V" "--version" "Print the version and exit")
          (Opts flag "-h" "--help" "Print this help and exit"))
    (pair (lit help) #f)))

(def %say (fn (_ fd text) (Sys fd-write fd text)))
(def %esc (fn (_ text) (Str8 append "\x1b" text)))
(def %err-text (fn (_ e) (match ((Err err? e) (Err text e)) ((str? e) e) (#t "error"))))

; The status line's parts for the board on DEVICE at BAUD: the help key
; at the start, the device in the middle, the line's settings at the end.
; On a narrow terminal the end is what is kept.
(def term-status
  (fn (_ device baud)
    (list " C-a z for help" device
      (Str8 append (term-num baud) " 8N1 | x-term " term-version " "))))

; The loop: a step at a time until one stops the run, the view kept the
; terminal's size while nothing comes.  A step draws only after something
; comes, so a resize draws the view itself.
(def %loop
  (fn (self a v)
    (unless (app-step! a 250)
      (let ((size (Term window 0)))
        (unless (if (= (first size) (view-cols v)) (= (rest size) (view-rows v)) #f)
          (do (view-size! v (rest size) (first size))
              (Sys fd-write 1 (%esc "[2J"))
              (view-draw! v 1)))))
    (if (null? (app-stopped a)) (self a v) (app-stopped a))))

(def %run
  (fn (_ device baud)
    ; x.sh parks the user's terminal on fd 3 while the boot stream holds
    ; fd 0; it is taken back.
    (guard (_ ()) (when (Sys isatty 3) (do (Sys dup2 3 0) (Sys close 3))))
    (def port (if (if (Term tty? 0) (Sys isatty 1) #f) (guard (e e) (port-open device baud)) ()))
    (match
      ((null? port) (do (%say 2 "x-term: not a terminal\n") 1))
      ((Err err? port) (do (%say 2 (Str8 append "x-term: " (%err-text port) "\n")) 1))
      (#t
        (do (app-resolve!)
            (def size (Term window 0))
            (def v (view-make (rest size) (first size) (term-status device baud)))
            (def a (app-make 0 1 (first port) v))
            (def token (Term raw! 0))
            (%say 1 (Str8 append (%esc "[?1049h") (%esc "[2J")))
            (view-draw! v 1)
            (def why (guard (e (%err-text e)) (%loop a v)))
            (%say 1 (Str8 append (%esc "[0m") (%esc "[?25h") (%esc "[?1049l")))
            (Term restore! 0 token)
            (port-close port)
            (if (str=? why "quit") 0
              (do (%say 2 (Str8 append "x-term: " why "\n")) 1)))))))

; ARGS, the command line after the launcher's options: the exit status.
(def term-main
  (fn (_ args)
    (def opts (Opts parse term-options args))
    (def device (Opts value opts "-D" (if (null? (Opts operands opts)) () (first (Opts operands opts)))))
    (def baud (guard (_ ()) ((fn (_ n) (if (number? n) n ())) (term-int (Opts value opts "-b" "9600") 10))))
    (match
      ((not (null? (Opts unknown opts)))
        (do (%say 2 (Str8 append "x-term: no such option: " (Opts unknown opts) "\n" (Opts usage term-options))) 2))
      ((Opts on? opts "-h") (do (%say 1 (Opts usage term-options)) 0))
      ((Opts on? opts "-V") (do (%say 1 (Str8 append "x-term " term-version "\n")) 0))
      ((null? device) (do (%say 2 (Str8 append "x-term: no device: give -D DEVICE\n" (Opts usage term-options))) 2))
      ((if (null? baud) #t (not (port-baud? baud)))
        (do (%say 2 (Str8 append "x-term: no such speed: " (Opts value opts "-b") "\n")) 2))
      (#t (%run device baud)))))

(provide term/cli term-main term-options term-version term-status)
