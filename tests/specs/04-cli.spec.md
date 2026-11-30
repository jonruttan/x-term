# The command line
# @weight 1

term/cli: minicom's options for a board, the help, and what is refused
before the port is opened.

## the help

### --help lists the options

```x
(import x/sys/opts)
(import term/cli term-options)
(Opts usage term-options)
```
---
    "Usage: x -l term -- [OPTIONS] [DEVICE]\n\nA serial terminal: the board on DEVICE, 8 data bits, no parity, one stop bit, no flow control.\nIn x-term, C-a z shows the commands and C-a x leaves.\n\n\t-b,--baudrate BAUD\tThe speed (default 9600)\n\t-D,--device DEVICE\tThe serial port\n\t-8,--8bit\t\tEvery byte passes as it is (always so)\n\t-V,--version\t\tPrint the version and exit\n\t-h,--help\t\tPrint this help and exit\n"

## refused

### an unknown option, a missing device, and a speed that is not a baud, each status 2

```x
(import term/cli term-main)
(list (term-main (list "-z")) (term-main (list "-b" "9600")) (term-main (list "-b" "12345" "-D" "/dev/null"))
      (term-main (list "-b" "fast" "/dev/null")))
```
---
    (2 2 2 2)

## the status line

### the help key, the device, and the speed and frame

```x
(import term/cli term-status)
(term-status "/dev/ttyUSB0" 9600)
```
---
    (" C-a z for help" "/dev/ttyUSB0" "9600 8N1 | x-term 0.1.0 ")
