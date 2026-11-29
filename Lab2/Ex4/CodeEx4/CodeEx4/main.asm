;===============================================================
; Lab 2 - Exercise 4: stopwatch mm:ss.t with START/STOP, LAP, RESET
;   SW4 START/STOP   SW5 LAP   SW8 RESET (only when stopped)
; Student: Vuong Phi Long        ID: ITITIU21238
; Kit: MPS 2026, ATmega32A @ 16 MHz
;===============================================================
.include "m32def.inc"

.equ    TRIM = 20                ;Ex 4c: 20 = no correction (9 ms + 20*50us = 10 ms)

.dseg
.org    0x0060
t_now:  .byte 3                  ;Y+0 tenths, Y+1 seconds, Y+2 minutes
t_lap:  .byte 3                  ;same layout

.cseg
.org    0x0000
        rjmp  reset
.org    INT_VECTORS_SIZE
reset:  ldi   r16, high(RAMEND)
        out   SPH, r16
        ldi   r16, low(RAMEND)
        out   SPL, r16
        ldi   r16, 0x1F
        out   DDRA, r16          ;LEDs: seconds in binary
        out   PORTB, r16         ;pull-ups on SW4..SW8
        mov   r15, r16           ;previous button state = all released
        clr   r13                ;r13 = RUN flag (0 = stopped)
        clr   r25                ;r25 = lap valid flag (0 = no lap yet)
        rcall clear_time
        ldi   r28, low(t_lap)    ;clear t_lap as well
        ldi   r29, high(t_lap)
        clr   r16
        std   Y+0, r16
        std   Y+1, r16
        std   Y+2, r16
        rcall lcd_init

        ldi   r20, 0             ;static label "Time "
        ldi   r21, 0
        rcall lcd_gotoxy
        ldi   r30, low(s_time*2)
        ldi   r31, high(s_time*2)
        rcall lcd_puts
        ldi   r20, 1             ;static label "Lap "
        ldi   r21, 0
        rcall lcd_gotoxy
        ldi   r30, low(s_lap*2)
        ldi   r31, high(s_lap*2)
        rcall lcd_puts
        rcall show_time
        rcall show_lap

;---- main loop: ten 10 ms slices = one 0.1 s tick ----
main:   clr   r12                ;r12 = slice counter
slice:  ldi   r24, 9
        rcall delay_ms           ;9 ms of the slice
        mov   r16, r12
        cpi   r16, 9
        brne  sl_full
        ldi   r17, TRIM          ;Ex 4c: last slice = 9 ms + TRIM x 50 us
sl_tr:  rcall delay_50us
        dec   r17
        brne  sl_tr
        rjmp  sl_keys
sl_full:
        ldi   r24, 1
        rcall delay_ms           ;9 ms + 1 ms = 10 ms
sl_keys:
        rcall keys               ;r14 = new presses
        rcall do_keys
        inc   r12
        mov   r16, r12
        cpi   r16, 10
        brlo  slice
        tst   r13
        breq  main               ;stopped: no tick
        rcall tick
        rcall show_time
        rjmp  main

;---- keys: edge detection, r14 = new presses (drivers keep r14) ----
keys:   in    r16, PINB
        andi  r16, 0x1F          ;now: 0 = pressed
        mov   r17, r16
        com   r16                ;pressed = 1
        and   r16, r15           ;... and released at the last look (r15)
        mov   r15, r17           ;remember the state for next time
        mov   r14, r16           ;r14 = new presses
        ret

;---- do_keys: act on r14 (bit0 SW4, bit1 SW5, bit4 SW8) ----
do_keys:
        sbrs  r14, 0             ;SW4 = START/STOP ?
        rjmp  dk_lap
        ldi   r16, 1
        eor   r13, r16           ;toggle RUN flag
        clr   r12                ;restart the 0.1 s counting
        rcall show_time          ;RUN on / off
dk_lap: sbrs  r14, 1             ;SW5 = LAP ?
        rjmp  dk_rst
        rcall lap
        rcall show_lap
dk_rst: sbrs  r14, 4             ;SW8 = RESET ?
        ret
        tst   r13
        brne  dk_end             ;running -> ignored
        rcall clear_time
        rcall show_time
dk_end: ret

;---- tick: t_now + 0.1 s ----
tick:   ldi   r28, low(t_now)
        ldi   r29, high(t_now)
        ldd   r16, Y+0
        inc   r16                ;tenths + 1
        std   Y+0, r16
        cpi   r16, 10
        brlo  tk_end
        clr   r16
        std   Y+0, r16
        ldd   r16, Y+1
        inc   r16                ;seconds + 1
        std   Y+1, r16
        cpi   r16, 60
        brlo  tk_end
        clr   r16
        std   Y+1, r16
        ldd   r16, Y+2
        inc   r16                ;minutes + 1
        cpi   r16, 100
        brlo  tk_min
        clr   r16                ;99:59.9 -> 00:00.0
tk_min: std   Y+2, r16
tk_end: ret

;---- lap: copy t_now -> t_lap (3 bytes) ----
lap:    ldi   r26, low(t_now)
        ldi   r27, high(t_now)
        ldi   r28, low(t_lap)
        ldi   r29, high(t_lap)
        ldi   r17, 3
lp_cp:  ld    r16, X+            ;read a byte of t_now, X -> next
        st    Y+, r16            ;store it in t_lap,   Y -> next
        dec   r17
        brne  lp_cp
        ldi   r25, 1             ;a lap exists now
        ret

;---- clear_time: t_now = 00:00.0 ----
clear_time:
        ldi   r28, low(t_now)
        ldi   r29, high(t_now)
        clr   r16
        std   Y+0, r16
        std   Y+1, r16
        std   Y+2, r16
        ret

;---- show_time: line 0 "Time mm:ss.t RUN", seconds on the LEDs ----
show_time:
        ldi   r20, 0
        ldi   r21, 5
        rcall lcd_gotoxy
        ldi   r28, low(t_now)
        ldi   r29, high(t_now)
        rcall print_time
        ldi   r16, ' '
        rcall lcd_data
        ldi   r30, low(s_run*2)
        ldi   r31, high(s_run*2)
        tst   r13
        brne  sh_p
        ldi   r30, low(s_stop*2)
        ldi   r31, high(s_stop*2)
sh_p:   rcall lcd_puts           ;"RUN" or three blanks
        ldd   r16, Y+1           ;Y still -> t_now
        andi  r16, 0x1F
        out   PORTA, r16         ;seconds in binary (5 LEDs)
        ret

;---- show_lap: line 1 "Lap mm:ss.t" or "Lap --:--.-" ----
show_lap:
        ldi   r20, 1
        ldi   r21, 4
        rcall lcd_gotoxy
        tst   r25
        brne  sl_val
        ldi   r30, low(s_nolap*2)
        ldi   r31, high(s_nolap*2)
        rjmp  lcd_puts
sl_val: ldi   r28, low(t_lap)
        ldi   r29, high(t_lap)
        rjmp  print_time

;---- print_time: Y -> (tenths, seconds, minutes), prints mm:ss.t ----
print_time:
        ldd   r20, Y+2
        rcall print_dec2         ;mm
        ldi   r16, ':'
        rcall lcd_data
        ldd   r20, Y+1
        rcall print_dec2         ;ss
        ldi   r16, '.'
        rcall lcd_data
        ldd   r16, Y+0
        ori   r16, 0x30          ;digit 0..9 -> ASCII
        rjmp  lcd_data           ;t

;---- print_dec2: r20 (0..99) -> two ASCII digits; changes r16-r20 ----
print_dec2:
        clr   r19
pd_t:   cpi   r20, 10
        brlo  pd_o
        subi  r20, 10
        inc   r19                ;tens
        rjmp  pd_t
pd_o:   ldi   r16, '0'
        add   r16, r19
        rcall lcd_data
        ldi   r16, '0'
        add   r16, r20
        rjmp  lcd_data

s_time:  .db  "Time ", 0
s_lap:   .db  "Lap ", 0, 0
s_nolap: .db  "--:--.-", 0
s_run:   .db  "RUN", 0
s_stop:  .db  "   ", 0

.include "lcd4.inc"              ;or "my_lcd.inc"
.include "delay.inc"
.include "lcdutil.inc"