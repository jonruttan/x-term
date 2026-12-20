# The keys
# @weight 1

term/keys: what is typed, to the port or as a command after C-a.  A
read answers (STATE . ACTIONS); the state carries a C-a, or the help
shown, from one read to the next.

## to the port

### bytes typed go to the port, in one action

```x
(import term/keys keys-read)
(keys-read 0 (list 104 105 13))
```
---
    (0 ('send 104 105 13))

### C-a twice sends one C-a

```x
(import term/keys keys-read)
(keys-read 0 (list 1 1 98))
```
---
    (0 ('send 1 98))

## commands

### C-a x leaves, after what came before it is sent

```x
(import term/keys keys-read)
(keys-read 0 (list 97 1 120))
```
---
    (0 ('send 97) ('command . 'quit))

### C-a f sends a break, as does C-a F

```x
(import term/keys keys-read)
(list (keys-read 0 (list 1 102 97)) (keys-read 0 (list 1 70)))
```
---
    ((0 ('command . 'break) ('send 97)) (0 ('command . 'break)))

### C-a at the end of one read takes the first byte of the next

```x
(import term/keys keys-read)
(list (keys-read 0 (list 1)) (keys-read 1 (list 81)))
```
---
    ((1) (0 ('command . 'quit)))

### a key after C-a that names no command is dropped

```x
(import term/keys keys-read)
(keys-read 0 (list 1 107 99))
```
---
    (0 ('send 99))

## the help

### C-a z shows it, and the next key closes it and is dropped

```x
(import term/keys keys-read)
(list (keys-read 0 (list 1 122)) (keys-read 2 (list 32 100)))
```
---
    ((2 ('command . 'help)) (0 ('command . 'close) ('send 100)))

### a command's letter, or C-a and one, closes it and runs the command

```x
(import term/keys keys-read)
(list (keys-read 2 (list 120)) (keys-read 2 (list 1 120)))
```
---
    ((0 ('command . 'close) ('command . 'quit)) (0 ('command . 'close) ('command . 'quit)))

## the cursor keys

### ESC [ A to D go as ESC O A to D, other sequences as they are

```x
(import term/keys keys-cursor)
(keys-cursor (list 27 91 65 27 91 49 126 27 91 68 120))
```
---
    (27 79 65 27 91 49 126 27 79 68 120)
