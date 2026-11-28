; # x-term -- a serial terminal on x-lang
;
; ## lib/term/run.x -- the entry
;
; @description `x -l term -- [OPTIONS] [DEVICE]`
; @author [Jon Ruttan](jonruttan@gmail.com)
; @copyright 2026 Jon Ruttan
; @license MIT No Attribution (MIT-0)
(module term/run)
(import term/cli term-main)

(set! %lang-name "term")
(set! %repl-prompt "term> ")

; The flags x-os's launcher passes ahead of the operands, the engine's
; and not the program's.
(def %engine-flag?
  (fn (_ a) (List any? (fn (_ f) (str=? a f)) (list "--batch" "--quiet" "--no-color"))))
(def %operands
  (fn (self l) (if (if (null? l) #f (%engine-flag? (first l))) (self (rest l)) l)))

(def main
  (fn (_) (Sys exit (term-main (%operands (rest (Sys args (lit program))))))))

(provide term/run main)
