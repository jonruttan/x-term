# x-term

A serial terminal written in [x-lang](https://github.com/jonruttan/x-lang),
after minicom: a board on a serial port, its screen kept as a VT102 keeps
one, a status line under it, and commands after C-a.

    x -l term -- [-b BAUD] [-8] [-D DEVICE | DEVICE]

    x -l term -- -b 9600 -8 -D /dev/ttyUSB0
    x -l term -- /dev/cu.usbserial-A105QHUK
    x -l term -- --help

minicom's command line for a board works with only the command changed:
`-b` the speed (default 9600), `-D` the device, and `-8` taken and
changing nothing, since every byte passes as it is. The device may be the
operand instead.

## Install

It needs x-lang at the release `bundle.xon` declares, the screen
library [x-lib-vt](https://github.com/jonruttan/x-lib-vt), the widget
library [x-lib-tui](https://github.com/jonruttan/x-lib-tui) and the
serial-port library [x-lib-serial](https://github.com/jonruttan/x-lib-serial).

    make install    copies the bundle to <share>/bundles/term

## The port

The port is x-lib-serial's `Serial`. It is set to the speed both ways,
8 data bits, no parity and one stop bit, with no flow control and the
modem lines ignored. Bytes pass through unchanged in both directions: no
carriage return is added or taken. Its settings are put back when x-term
leaves, all but HUPCL, which stays off, so leaving x-term leaves DTR and
RTS as they are. Opening the port raises DTR and RTS, as the kernel does
for every open.

## The screen

The board's screen takes every row but the last, which is the status
line, a Bar of x-lib-tui's: the help key, the device, then the speed and
the frame, which are what stays when the terminal is narrow. What the
board sends is read as a
VT102 reads it, with x-lib-vt, and the rows that change are drawn. The
terminal is raw, with no signal keys, so C-c goes to the board. When the
board's program asks for its cursor keys as SS3 (`ESC [ ? 1 h`), the
arrows go as `ESC O A` to `D`.

## Commands

C-a, then:

    x q  leave x-term
    f    send a break: the line held at zero for a quarter to half a second
    z    the commands, in a Dialog of x-lib-tui's over the screen
    C-a  send C-a

While the box is shown, the next key closes it: a command's letter runs
the command, and any other key is dropped.

## Not yet

Capture to a file, local echo, a line feed added to each carriage return,
sending a file as text or Intel HEX, XMODEM both ways, named ports, the
and the port's settings changed in x-term.

## Tests

    make test     the suite
    make check    the suite against tests/contract/known-failures.txt

A pseudo-terminal stands in for the board: x-term opens its slave as the
port, and a spec plays the master. Another plays the terminal x-term is
drawn on.

## Licence

MIT No Attribution (MIT-0).
