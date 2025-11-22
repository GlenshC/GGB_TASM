
.286
.model small
.stack 100h
.DATA

CRLF EQU 13,10
CONST_SEL_MIN EQU 1
CONST_SEL_MAX EQU 23

MSG_EXIT db CRLF,"Exit$"
MSG_UP db 1Eh, '$'
MSG_DOWN db 1Fh, '$'
MSG_RIGHT db 10h, '$'
MSG_LEFT db 11h, '$'

VAR_SEL_IDX dw 0

VBUFFER db 25 dup (' '), "Chop-Chop Food Ordering System", 25 dup (' ')
        db 80 dup (' ')
        db 80 dup (' ')
        db 37 dup (' '), "Glensh", 37 dup (' ')
        db 80 dup (' ')
        db 80 dup (' ')
        db 80 dup (' ')
        db 80 dup (' ')
        db 80 dup (' ')
        db 80 dup (' ')
        db 80 dup (' ')
        db 80 dup (' ')
        db 80 dup (' ')
        db 80 dup (' ')
        db 80 dup (' ')
        db 80 dup (' ')
        db 80 dup (' ')
        db 80 dup (' ')
        db 80 dup (' ')
        db 80 dup (' ')
        db 80 dup (' ')
        db 80 dup (' ')
        db 80 dup (' ')
        db 80 dup (' ')
        db 78 dup (' ')
        db '$'


.CODE




f_pusha MACRO
    ; params +16
    ; returnAddr 14
    push ax; 12
    push bx; 10
    push cx; 8
    push dx; 6
    push si; 4
    push di; 2
    push bp; 0
ENDM

f_popa MACRO
    pop bp;
    pop di;
    pop si;
    pop dx;
    pop cx;
    pop bx;
    pop ax;
ENDM

f_clamp MACRO val, min, max
    mov ax, val
    mov bx, min
    mov cx, max
    call p_clamp
ENDM

f_set_colorc MACRO color, count
    push color
    push count
    call p_set_color
ENDM

;description
p_set_color PROC
    f_pusha
    mov bp, sp
    mov ah, 09h
    mov bx, [bp+18]
    mov cx, [bp+16]
    int 10h
    f_popa
    ret
p_set_color ENDP


f_print MACRO string
    mov ah, 09h
    lea dx, string
    int 21h
ENDM

; zf -> 0 = no key, 1 = key available for reading
p_check_keyevent PROC
    mov ah, 1h
    int 16h
    ret    
p_check_keyevent ENDP

; () -> al: ascii, ah: scan_code
p_read_keyevent PROC
    mov ah, 0h
    int 16h
    ret    
p_read_keyevent ENDP

; () -> al: shift_flags
p_get_keyflags PROC
    mov ah, 2h
    int 16h
    ret
p_get_keyflags ENDP


p_clear_scr PROC
    f_pusha
    mov ah, 06h     
    mov al, 0       
    mov bh, 01Eh ; change color here 
    mov cx, 0       
    mov dx, 184Fh   
    int 10h

    mov ah, 02h
    mov bh, 0
    mov dh, 0
    mov dl, 0
    int 10h

    f_popa
    ret  
p_clear_scr ENDP


f_owcolor MACRO row, col, count, color 
    push row
    push col
    push count
    push color
    call p_owcolor
ENDM

; overwrites the video buffer colors
; params(w ROW, w COL, w COUNT, w COLOR) -> void
p_owcolor PROC
    f_pusha
    mov bp, sp

    mov ax, 0B800h      ; video memory segment
    mov es, ax

    mov bx, [bp+22]
    mov ax, bx
    mov cx, 80
    mul cx
    mov dx, [bp+20]
    add ax, dx
    shl ax, 1
    mov di, ax

    mov cx, [bp+18]
    mov bx, [bp+16]

    color_loop:
        mov byte ptr es:[di+1], bl
        add di, 2                  
    loop color_loop
    f_popa
    ret 8
p_owcolor ENDP

;description
p_display_gui PROC
    f_pusha
    call p_clear_scr
    f_print VBUFFER
    mov ax, VAR_SEL_IDX
    f_owcolor ax, 0, 80, 3Eh ; selection
    f_owcolor 0, 0, 80, 70h ; header
    f_owcolor 24, 0, 80, 70h ; footer
    f_popa
    ret
p_display_gui ENDP

; clamp ax to be within bx and cx, bx<=ax<=cx
p_clamp PROC
    cmp ax, bx
    jl label_clamp_min
    cmp ax, cx
    jg label_clamp_max
    jmp label_clamp_end
    label_clamp_min:
        mov ax, bx
        jmp label_clamp_end
    label_clamp_max:
        mov ax, cx
    label_clamp_end:
        ret
p_clamp ENDP

main:
    mov ax, @data
    mov ds, ax

    call p_display_gui
main_loop:
    f_set_colorc 077h, 2 
    call p_check_keyevent
    jz main_loop

    call p_read_keyevent 
    cmp ah, 4Bh ; left
    je key_left
    cmp ah, 4Dh ; right
    je key_right
    cmp ah, 48h ; up
    je key_up
    cmp ah, 50h ; down
    je key_down
    
    cmp ah, 01h ; esc
    je key_escape

update_src:
    call p_display_gui    
    jmp main_loop
key_left:
    f_print MSG_LEFT
    jmp update_src
key_right:
    f_print MSG_RIGHT
    jmp update_src
key_up:
    mov ax, VAR_SEL_IDX
    sub ax, 1
    cmp ax, 24
    f_clamp ax, CONST_SEL_MIN, CONST_SEL_MAX
    mov VAR_SEL_IDX, ax
    
    f_print MSG_UP
    jmp update_src
key_down:
    mov ax, VAR_SEL_IDX
    add ax, 1
    f_clamp ax, CONST_SEL_MIN, CONST_SEL_MAX
    mov VAR_SEL_IDX, ax
    
    f_print MSG_DOWN
    jmp update_src

key_escape:
    f_print MSG_EXIT
    int 27h

end main