; # x-term -- a serial terminal on x-lang
;
; ## lib/term/num.x -- numbers to and from text
;
; @author [Jon Ruttan](jonruttan@gmail.com)
; @copyright 2026 Jon Ruttan
; @license MIT No Attribution (MIT-0)
;
; The conversion and its types are fetched once, as the file loads: a
; fetch in the call costs more than the conversion, and every draw writes
; the cursor's place.
(module term/num)

(def %convert (prim-ref (lit convert) (lit to)))
(def %STRING (Type named STRING))
(def %INTEGER (Type named INTEGER))

(def term-num (fn (_ n) (%convert n %STRING 10)))
(def term-int (fn (_ text base) (%convert text %INTEGER base)))

(provide term/num term-num term-int)
