;===============================================================
; Lab 2 - Exercise 2: 8-bit press counter shown in decimal
; Student: Vuong Phi Long   ID: ITITIU21238
; Kit: MPS 2026, ATmega32A @ 16 MHz
;
; SW4 (PB0) = +1, SW5 (PB1) = -1, SW6 (PB2) = +10, SW8 (PB4) = clear
; COUNT lives in r23 (0..255, 8-bit wrap-around)
; LCD line 0: "Count = ddd"     line 1: "$hh bbbbbbbb"
; LEDs LED6..LED10 (PA4..PA0) show the low five bits of COUNT
; Register rule: r23 and r12..r14 are never changed by the drivers
;===============================================================
.include "m32def.inc"

.org 0x0000
        rjmp reset                  ; reset vector
.org INT_VECTORS_SIZE               ; program starts after the vector table

reset:  ldi  r16, high(RAMEND)      ; stack pointer -> top of SRAM
        out  sph, r16
        ldi  r16, low(RAMEND)
        out  spl, r16

        ldi  r16, 0x1F              ; PA0..PA4 = outputs (LEDs)
        out  ddra, r16
        ldi  r16, 0x00              ; PORTB = inputs (buttons)
        out  ddrb, r16
        ldi  r16, 0x1F              ; pull-ups on PB0..PB4
        out  portb, r16

        rcall lcd_init              ; 4-bit init, display on, clear
        clr  r23                    ; COUNT = 0
        rcall show                  ; show the start value

poll:   sbis pinb, 0                ; SW4 released? skip. pressed -> +1
        rjmp up1
        sbis pinb, 1                ; SW5 pressed -> -1
        rjmp down1
        sbis pinb, 2                ; SW6 pressed -> +10
        rjmp up10
        sbis pinb, 4                ; SW8 pressed -> clear
        rjmp clear
        rjmp poll                   ; nothing pressed

up1:    inc  r23                    ; 255 + 1 -> 0 (8-bit wrap)
        rjmp done
down1:  dec  r23                    ; 0 - 1 -> 255
        rjmp done
up10:   subi r23, -10               ; add 10 (there is no ADDI)
        rjmp done
clear:  clr  r23

done:   rcall show                  ; update LCD and LEDs
        ldi  r24, 20
        rcall delay_ms              ; 20 ms debounce (press)
wait_rel:
        in   r16, pinb              ; read buttons
        andi r16, 0x17              ; mask PB0, PB1, PB2, PB4
        cpi  r16, 0x17              ; all released?
        brne wait_rel               ; no -> keep waiting
        ldi  r24, 20
        rcall delay_ms              ; 20 ms debounce (release)
        rjmp poll

;---------------------------------------------------------------
; show: write COUNT (r23) to the LCD and the LEDs
;---------------------------------------------------------------
show:   ldi  r20, 0                 ; row 0
        ldi  r21, 0                 ; column 0
        rcall lcd_gotoxy
        ldi  r30, low(t_count*2)    ; Z = byte address of the string
        ldi  r31, high(t_count*2)
        rcall lcd_puts              ; "Count = "
        mov  r20, r23
        rcall print_dec3            ; three characters, e.g. " 42"

        ldi  r20, 1                 ; row 1
        ldi  r21, 0
        rcall lcd_gotoxy
        ldi  r16, '$'
        rcall lcd_data
        mov  r20, r23
        rcall lcd_print_hex         ; two hex digits
        ldi  r16, ' '
        rcall lcd_data
        mov  r20, r23
        rcall lcd_print_bin         ; eight characters 0/1

        mov  r16, r23
        andi r16, 0x1F              ; low five bits only
        out  porta, r16             ; LED10 = bit 0 ... LED6 = bit 4
        ret

;---------------------------------------------------------------
; print_dec3: r20 (0..255) -> three characters, leading zeros blank
;   " 7"-> "  7", " 42", "123", and "105" keeps its tens digit
;---------------------------------------------------------------
print_dec3:
        rcall bin2dec               ; r22 = hundreds, r21 = tens, r20 = units
        mov  r12, r22               ; keep the digits in registers the
        mov  r13, r21               ; drivers do not change
        mov  r14, r20

        tst  r12
        brne pd_hund                ; hundreds <> 0: print all three digits
        ldi  r16, ' '               ; hundreds = 0: blank
        rcall lcd_data
        tst  r13
        brne pd_tens                ; tens <> 0: print tens and units
        ldi  r16, ' '               ; tens = 0 too: blank
        rcall lcd_data
        rjmp pd_units
pd_hund:
        mov  r16, r12
        ori  r16, 0x30              ; digit -> ASCII
        rcall lcd_data
pd_tens:
        mov  r16, r13
        ori  r16, 0x30
        rcall lcd_data
pd_units:
        mov  r16, r14
        ori  r16, 0x30
        rcall lcd_data
        ret

;---------------------------------------------------------------
; bin2dec: r20 (0..255) -> r22 hundreds, r21 tens, r20 units
; division by repeated subtraction (Lecture 4A, Example 5-8)
;---------------------------------------------------------------
bin2dec:
        clr  r22
b2d_h:  cpi  r20, 100
        brlo b2d_t0                 ; less than 100 left
        subi r20, 100               ; take one hundred away
        inc  r22                    ; one more hundred
        rjmp b2d_h
b2d_t0: clr  r21
b2d_t:  cpi  r20, 10
        brlo b2d_end                ; branch if lower (unsigned)
        subi r20, 10
        inc  r21                    ; one more ten
        rjmp b2d_t                  ; and test again
b2d_end:
        ret                         ; the remainder in r20 = units

;---------------------------------------------------------------
t_count: .db "Count = ", 0, 0       ; 8 characters + 0 + padding = even

.include "lcd4.inc"
.include "lcdutil.inc"
.include "delay.inc"
