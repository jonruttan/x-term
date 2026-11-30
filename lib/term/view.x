; # x-term -- a serial terminal on x-lang
;
; ## lib/term/view.x -- the terminal x-term draws: the board's screen and a status line
;
; @author [Jon Ruttan](jonruttan@gmail.com)
; @copyright 2026 Jon Ruttan
; @license MIT No Attribution (MIT-0)
;
; The board's screen takes every row of the terminal but the last, which
; is the status line.  The help, when it is shown, is a box over the
; middle of the board's screen.  Each of the three is a screen of
; x-lib-vt's, rendered at its place: the bytes the board sends are read
; into the board's screen as a VT102 reads them, and the status line and
; the box are tui's Bar and Dialog, written into theirs a line at a time.
; A draw writes the rows that changed, then puts the cursor where the
; board's screen has it.
;
; A view is a vector: 0 the board's screen, 1 the status line's, 2 the
; box's or nil, 3 rows, 4 columns, 5 the status parts, 6 the box's lines.
; The status parts are (START MIDDLE END), as Bar line takes them.
(module term/view)

(import x/type/vector)
(import x/tui/style)
(import tui/tile Tile tile-width tile-lines)
(import tui/bar Bar)
(import tui/dialog Dialog)
(import vt/vt vt-make vt-make-history vt-feed! vt-render! vt-out vt-origin! vt-touch! vt-carry vt-cursor
  vt-cursor-shown? vt-cursor-keys? vt-row)
(import x/core/doors str-make str->ptr ptr->int ptr-call str-byte-len ffi-dlopen ffi-dlsym int/)
(import term/num term-num)

; libc's write, looked up as a run starts: a handle is a fact of the
; process.
(def %c-write ())
(def view-resolve! (fn (_) (set! %c-write (ffi-dlsym (ffi-dlopen () 1) "write"))))

(def %esc (fn (_ text) (Str8 append "\x1b" text)))

; TEXT read into the screen H.
(def %feed! (fn (_ h text) (vt-feed! h (ptr->int (str->ptr text)) (str-byte-len text)) h))

(def %reverse-style (Style make (lit (reverse)) () ()))
(def %bold-style (Style make (lit (bold)) () ()))

; The tile T written into the screen H, a line to a row from the top.
(def %tile!
  (fn (_ h t)
    (List for-each
      (fn (_ i)
        (%feed! h (Str8 append (%esc "[") (term-num (+ i 1)) ";1H" (%esc "[0m")
                    (Tile string (list (tile-width t) (list (List ref i (tile-lines t))))))))
      (List range 0 (Tile height t)))
    h))

; The status line's screen for COLS columns, the PARTS a Bar in reverse.
(def %status
  (fn (_ cols parts)
    (%tile! (vt-origin! (vt-make-history 1 cols 0) 0 0)
      (Bar line cols (first parts) (first (rest parts)) (first (rest (rest parts))) %reverse-style))))

; The help's LINES as a Dialog, centred over ROWS x COLS: its screen, or
; nil when there is no room for it.
(def %box
  (fn (_ rows cols lines)
    (def t (Dialog tile (Dialog make "" lines ()) (lit ascii) %bold-style))
    (def w (Tile width t))
    (def n (Tile height t))
    (if (if (< cols w) #t (< rows n)) ()
      (%tile! (vt-origin! (vt-make-history n w 0) (int/ (- rows n) 2) (int/ (- cols w) 2)) t))))

; A view of ROWS x COLS, the status line showing PARTS.
(def view-make
  (fn (_ rows cols parts)
    (def v (Vector make 7 ()))
    (Vector set! 0 (vt-origin! (vt-make (- rows 1) cols) 0 0) v)
    (Vector set! 3 rows v)
    (Vector set! 4 cols v)
    (view-status! v parts)))

; The view at a new size: the board's screen keeps what fits, and every
; row is drawn again.
(def view-size!
  (fn (_ v rows cols)
    (Vector set! 3 rows v)
    (Vector set! 4 cols v)
    (Vector set! 0 (vt-origin! (vt-carry (view-screen v) (- rows 1) cols) 0 0) v)
    (view-status! v (Vector ref 5 v))
    (unless (null? (Vector ref 6 v)) (view-help! v (Vector ref 6 v)))
    (vt-touch! (view-screen v))
    v))

(def view-rows (fn (_ v) (Vector ref 3 v)))
(def view-cols (fn (_ v) (Vector ref 4 v)))
(def view-screen (fn (_ v) (Vector ref 0 v)))
(def view-help? (fn (_ v) (not (null? (Vector ref 2 v)))))

; The status line set to PARTS.
(def view-status!
  (fn (_ v parts)
    (Vector set! 5 parts v)
    (Vector set! 1 (vt-origin! (%status (view-cols v) parts) (- (view-rows v) 1) 0) v)
    v))

; The help shown, LINES in a box.
(def view-help!
  (fn (_ v lines)
    (Vector set! 6 lines v)
    (Vector set! 2 (%box (- (view-rows v) 1) (view-cols v) lines) v)
    v))

; The help closed, and the board's screen drawn again where it was.
(def view-close!
  (fn (_ v)
    (Vector set! 2 () v)
    (Vector set! 6 () v)
    (vt-touch! (view-screen v))
    v))

; LEN bytes at the address P, as the board sent them.
(def view-feed! (fn (_ v p len) (vt-feed! (view-screen v) p len) v))

; Whether the board's program wants its cursor keys as SS3.
(def view-cursor-keys? (fn (_ v) (vt-cursor-keys? (view-screen v))))

; Row R of the board's screen, as text.
(def view-row (fn (_ v r) (vt-row (view-screen v) r)))

(def %render! (fn (_ fd h) ((fn (_ n) (when (< 0 n) (ptr-call %c-write fd (vt-out h) n))) (vt-render! h))))

; What changed written to FD: the board's screen, the status line, the
; box, then the cursor, where the board's screen has it and shown as its
; program asks, hidden while the box is up.
(def view-draw!
  (fn (_ v fd)
    (def h (view-screen v))
    (%render! fd h)
    (%render! fd (Vector ref 1 v))
    (unless (null? (Vector ref 2 v)) (do (vt-touch! (Vector ref 2 v)) (%render! fd (Vector ref 2 v))))
    (def at (vt-cursor h))
    (def col (if (< (rest at) (view-cols v)) (rest at) (- (view-cols v) 1)))
    (def cursor
      (Str8 append (%esc "[") (term-num (+ 1 (first at))) ";" (term-num (+ 1 col)) "H"
        (%esc (if (if (vt-cursor-shown? h) (null? (Vector ref 2 v)) #f) "[?25h" "[?25l"))))
    (ptr-call %c-write fd (str->ptr cursor) (str-byte-len cursor))
    v))

(provide term/view view-resolve! view-make view-size! view-rows view-cols view-screen view-help? view-status!
  view-help! view-close! view-feed! view-cursor-keys? view-row view-draw!)
