;===============================================================
; Lab 2 - Exercise 1: arithmetic and logic flags explorer
; Student: Vuong Phi Long   ID: ITITIU21238
; Kit: MPS 2026, ATmega32A @ 16 MHz
;
; SW4 (PB0) = ADD   SW5 (PB1) = SUB   SW6 (PB2) = AND
; SW7 (PB3) = OR    SW8 (PB4) = EOR
; Line 0: "AA+BB=RR"  (operands, operator, result in hex)
; Line 1: "SREG ITHSVNZC" (a letter = flag set, '-' = flag clear)
; Register rule: r2, r22, r23, r25 are never changed by the drivers
;===============================================================
.include "m32def.inc"

.equ OPA = 0x55                     ; first operand (change, then rebuild)
.equ OPB = 0x55                     ; second operand

.org 0x0000
        rjmp reset                  ; reset vector
.org INT_VECTORS_SIZE               ; program starts after the vector table

reset:  ldi  r16, high(RAMEND)      ; stack pointer -> top of SRAM
        out  sph, r16
        ldi  r16, low(RAMEND)
        out  spl, r16

        ldi  r16, 0x00              ; PORTB = inputs (buttons)
        out  ddrb, r16
        ldi  r16, 0x1F              ; pull-ups on PB0..PB4
        out  portb, r16

        rcall lcd_init              ; 4-bit init, display on, clear
        ldi  r30, low(t_start*2)
        ldi  r31, high(t_start*2)
        rcall lcd_puts              ; "Press SW4...SW8"

poll:   sbis pinb, 0                ; SW4 pressed -> ADD
        rjmp do_add
        sbis pinb, 1                ; SW5 pressed -> SUB
        rjmp do_sub
        sbis pinb, 2                ; SW6 pressed -> AND
        rjmp do_and
        sbis pinb, 3                ; SW7 pressed -> OR
        rjmp do_or
        sbis pinb, 4                ; SW8 pressed -> EOR
        rjmp do_eor
        rjmp poll                   ; nothing pressed

do_add: ldi  r22, OPA
        ldi  r23, OPB
        add  r22, r23               ; r22 = A + B
        in   r2, sreg               ; save the flags at once!
        ldi  r25, '+'
        rjmp show

do_sub: ldi  r22, OPA
        ldi  r23, OPB
        sub  r22, r23               ; r22 = A - B
        in   r2, sreg
        ldi  r25, '-'
        rjmp show

do_and: ldi  r22, OPA
        ldi  r23, OPB
        clc                         ; logic instructions leave C and H
        clh                         ; unchanged, so clear them first
        and  r22, r23               ; r22 = A AND B (V = 0, N, Z, S set)
        in   r2, sreg
        ldi  r25, '&'
        rjmp show

do_or:  ldi  r22, OPA
        ldi  r23, OPB
        clc
        clh
        or   r22, r23               ; r22 = A OR B
        in   r2, sreg
        ldi  r25, '|'
        rjmp show

do_eor: ldi  r22, OPA
        ldi  r23, OPB
        clc
        clh
        eor  r22, r23               ; r22 = A EOR B
        in   r2, sreg
        ldi  r25, '^'

;---------------------------------------------------------------
; show: line 0 = "AA<op>BB=RR", line 1 = "SREG ITHSVNZC"
;---------------------------------------------------------------
show:   ldi  r16, 0x01
        rcall lcd_cmd               ; clear the display
        ldi  r20, OPA
        rcall lcd_print_hex         ; first operand
        mov  r16, r25
        rcall lcd_data              ; operator character
        ldi  r20, OPB
        rcall lcd_print_hex         ; second operand
        ldi  r16, '='
        rcall lcd_data
        mov  r20, r22
        rcall lcd_print_hex         ; result
        ldi  r20, 1                 ; row 1
        ldi  r21, 0                 ; column 0
        rcall lcd_gotoxy
        ldi  r30, low(t_sreg*2)
        ldi  r31, high(t_sreg*2)
        rcall lcd_puts              ; "SREG "
        mov  r20, r2
        rcall lcd_print_flags       ; ITHSVNZC from the saved SREG

        ldi  r24, 20
        rcall delay_ms              ; 20 ms debounce (press)
wait_rel:
        in   r16, pinb
        andi r16, 0x1F              ; PB0..PB4
        cpi  r16, 0x1F              ; all released?
        brne wait_rel
        ldi  r24, 20
        rcall delay_ms              ; 20 ms debounce (release)
        rjmp poll

;---------------------------------------------------------------
t_start: .db "Press SW4...SW8", 0   ; 15 characters + 0 = 16 (even)
t_sreg:  .db "SREG ", 0             ; 5 characters + 0 = 6 (even)

.include "lcd4.inc"
.include "lcdutil.inc"
.include "delay.inc"
