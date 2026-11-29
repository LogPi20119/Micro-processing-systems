;===============================================================
; Lab 2 - Exercise 3a: LED light show from a look-up table (LPM)
; Student: Vuong Phi Long        ID: ITITIU21238
; Kit: MPS 2026, ATmega32A @ 16 MHz
;===============================================================
.include "m32def.inc"

.equ    END_MARK = 0x80          ;bit 7 is not an LED -> end of table

.org    0x0000
        rjmp  reset              ;reset vector
.org    INT_VECTORS_SIZE
reset:  ldi   r16, high(RAMEND)  ;stack pointer -> top of SRAM
        out   SPH, r16
        ldi   r16, low(RAMEND)
        out   SPL, r16

        ldi   r16, 0x1F
        out   DDRA, r16          ;PA0..PA4 -> LED10..LED6

again:  ldi   r30, low(show_tab*2)   ;Z -> first byte of the table
        ldi   r31, high(show_tab*2)

next:   lpm   r16, Z+            ;read one pattern, Z -> next byte
        cpi   r16, END_MARK      ;end of the table?
        breq  again              ;end of table: start over
        out   PORTA, r16
        ldi   r24, 150
        rcall delay_ms           ;150 ms per pattern
        rjmp  next

show_tab:                        ;bit 0 = LED10 ... bit 4 = LED6
        .db   0x01, 0x02, 0x04, 0x08, 0x10, 0x08, 0x04, 0x02   ;bounce
        ; ---- own patterns ----
        .db   0x01, 0x03, 0x07, 0x0F, 0x1F, 0x0F, 0x07, 0x03   ;filling bar
        .db   0x11, 0x0A, 0x04, 0x0A, 0x11, 0x0A, 0x04, 0x0A   ;two lights crossing
        .db   END_MARK, 0                                      ;0 = padding

.include "delay.inc"
.include "lcd4.inc"
.include "lcdutil.inc"