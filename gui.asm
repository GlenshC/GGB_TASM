
.286
.model small
.stack 100h
.data

CRLF EQU 13,10
CONST_SEL_MIN EQU 1
CONST_SEL_MAX EQU 23
CYAN_W EQU 3Fh
GREEN_W EQU 2Fh
GRAY_BLK EQU 70h
BLUE_W_BLINK EQU 9Fh

; corners
BORDER_C_TL EQU 218
BORDER_C_TR EQU 191
BORDER_C_BL EQU 192
BORDER_C_BR EQU 217 

; 3-intersection
BORDER_T_R EQU 180
BORDER_T_L EQU 195
BORDER_T_B EQU 193
BORDER_T_T EQU 194

; 4-intersection/cross
BORDER_CROSS EQU 197

; lines
BORDER_V EQU 179
BORDER_H EQU 196

MSG_EXIT db CRLF,"Exit$"
MSG_UP db 1Eh, '$'
MSG_DOWN db 1Fh, '$'
MSG_RIGHT db 10h, '$'
MSG_LEFT db 11h, '$'




VAR_LOGIN_FOCUS db 0 ; 0=user,1=password
VAR_CURSOR_ENABLED db 0
VAR_CURSOR_COLOR db '_', 9Fh
VAR_CURSOR_Y dw 10
VAR_CURSOR_X dw 24
VAR_CURSOR_W dw 1
VAR_CURSOR_H dw 1
VAR_SEL_IDX dw 1
; 23, 10
VBUFFER db 1999 dup (' ')
VBUFFER_END db '$'


; @TODO add stacked window where the top gets copied everytime to the vbuffer
VBUFFER_STACK dw 30 dup (0) ; (x,y),(w,h),(addr_var) 3 word ; 10 window
VBUFFER_STACK_SIZE dw 0

VCOLOR_STACK db 200 dup (0) ; up to 40 color stack ; x,y,w,h,color
VCOLOR_SIZE dw 0

SHADING_UH EQU 0DFh
SHADING_BH EQU 0DCh
SHADING_S EQU 0DBh

; 32x4
GUI_LANDING_X EQU 23D
GUI_LANDING_Y EQU 8d
GUI_LANDING_W EQU 33d
GUI_LANDING_H EQU 6d
GUI_LANDING db 13 dup (' '), "Log in", 13 dup (' '), SHADING_BH
            db ' ', 32 dup (SHADING_UH)
            db 33 dup (' ')
            db 33 dup (' ')
            db 13 dup (' '), "Sign Up", 12 dup (' '), SHADING_BH
            db ' ', 32 dup (SHADING_UH)
VAR_GUI_LANDING_SEL db 0

; LOGIN/SIGNUP GUI
GUI_LOGIN_X EQU 20d
GUI_LOGIN_Y EQU 6d
GUI_LOGIN_W EQU 38d
GUI_LOGIN_H EQU 8d
GUI_LOGIN           db BORDER_C_TL, 36 dup (BORDER_H), BORDER_C_TR
                    db BORDER_V,  9 dup (' ')
GUI_LOGIN_HEADER    db 27 dup (' '), BORDER_V
                    db BORDER_V, 1 dup (' '), "Username:", 26 dup (' '), BORDER_V
                    db BORDER_V, 2 dup (' ')
INPUT_USER          db 32 dup (' ')
                    db 2 dup (' '), BORDER_V
                    db BORDER_V, 1 dup (' '), "Password:", 26 dup (' '), BORDER_V
                    db BORDER_V, 2 dup (' ') 
DISPLAY_PWD         db 32 dup (' ')
                    db 2 dup (' '), BORDER_V
                    db BORDER_V, 2 dup (' ') 
LOGIN_ERR           db 32 dup (' ')
                    db 2 dup (' '), BORDER_V
                    db BORDER_C_BL, 36 dup (BORDER_H), BORDER_C_BR, '$'
LOGIN_KEYS  db 27 dup (' '), "ESC-Exit", 6 dup (' '), "ENTER-Submit", 27 dup (' ')
GUI_LOGIN_MODE_SIGNUP db "Create an account "
GUI_LOGIN_MODE_LOGIN db  "      Log in      "
INPUT_USER_SIZE dw 0
INPUT_PWD_SIZE dw 0
INPUT_PWD db 32 dup (' '), '$'
MSG_LOGIN_FAILED db "  Incorrect password or user.   "
BLANK_32         db "                                "


MSG_PWD db CRLF,"PASSWORD: "



.CODE

f_set_cursor_pos MACRO enabled, x, y
    mov byte ptr [VAR_CURSOR_ENABLED], enabled
    mov VAR_CURSOR_X, x
    mov VAR_CURSOR_Y, y
ENDM

f_set_cursor_color MACRO color
    mov byte ptr [VAR_CURSOR_COLOR+1], color
ENDM 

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


f_print MACRO string
    mov ah, 09h
    lea dx, string
    int 21h
ENDM


f_owcolor MACRO row, col, count, color 
    push row
    push col
    push count
    push color
    call p_owcolor
ENDM

f_color_set MACRO x, y,color 
    push y
    push x
    push color
    call p_color_set
ENDM


f_strcpy_offset MACRO dest, src, n 
    push offset dest
    push offset src
    push n
    call p_strcpy
ENDM
f_strcpy MACRO dest, src, n 
    push dest
    push src
    push n
    call p_strcpy
ENDM


f_rect_strcpy_offset MACRO dest, src, x1, y1, w1, h1, x2, y2, w2, h2
    push offset dest ; 34
    push offset src ; 32
    push x1 ; 30
    push y1 ; 28
    push w1 ; 26
    push h1 ; 24
    push x2 ; 22
    push y2 ; 20
    push w2 ; 18
    push h2 ; 16
    call p_rect_strcpy
ENDM

f_rect_strcpy MACRO dest, src, x1, y1, w1, h1, x2, y2, w2, h2
    push dest ; 34
    push src ; 32
    push x1 ; 30
    push y1 ; 28
    push w1 ; 26
    push h1 ; 24
    push x2 ; 22
    push y2 ; 20
    push w2 ; 18
    push h2 ; 16
    call p_rect_strcpy
ENDM

f_rect_set_color MACRO x,y,w,h,color
    push x
    push y
    push w
    push h
    push color
    call p_rect_set_color
ENDM

f_color_stack_push MACRO x,y,w,h,color
    push x
    push y
    push w
    push h
    push color
    call p_color_stack_push
ENDM

f_color_stack_popn MACRO count
    push count
    call p_color_stack_popn
ENDM

f_color_stack_pop MACRO
    call p_color_stack_pop
ENDM

f_vbuffer_stack_flush_push MACRO src,x,y,w,h
    f_vbuffer_stack_push src, x, y, w, h
    f_vbuffer_stack_flush
ENDM
f_vbuffer_stack_flush_push_offset MACRO src,x,y,w,h
    f_vbuffer_stack_push_offset src, x, y, w, h
    f_vbuffer_stack_flush
ENDM

f_vbuffer_stack_flush MACRO params
    call p_vbuffer_stack_flush
ENDM

f_vbuffer_stack_popn MACRO n
    push n
    call p_vbuffer_stack_popn
ENDM

f_vbuffer_stack_pop MACRO
    call p_vbuffer_stack_pop
ENDM

f_vbuffer_stack_push_offset MACRO src,x,y,w,h
    push offset src
    push x
    push y
    push w
    push h
    call p_vbuffer_stack_push
ENDM

f_vbuffer_stack_push MACRO src,x,y,w,h
    push offset src
    push x
    push y
    push w
    push h
    call p_vbuffer_stack_push
ENDM


f_set_cursor_state macro type, x, y, w, h, color
    mov VAR_CURSOR_X, x
    mov VAR_CURSOR_Y, y
    mov VAR_CURSOR_W, w
    mov VAR_CURSOR_H, h
    mov byte ptr [VAR_CURSOR_ENABLED], type
    mov word ptr [VAR_CURSOR_COLOR], color
endm 






p_draw_vbuffer proc
    push ax
    push dx
    mov VBUFFER_END, '$'
    f_print VBUFFER
    pop dx
    pop ax
    ret
p_draw_vbuffer endp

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

;description
p_color_stack_pop PROC
    push ax
    mov ax, VCOLOR_SIZE
    dec ax
    mov VCOLOR_SIZE, ax
    pop ax
    ret
p_color_stack_pop ENDP

p_color_stack_popn PROC
    f_pusha
    mov bp, sp
    mov bx, [bp+16] 

    mov ax, VCOLOR_SIZE
    cmp ax, bx
    jl label_color_stack_popn_zero 
    sub ax, bx
    mov VCOLOR_SIZE, ax
    jmp label_color_stack_popn_done
label_color_stack_popn_zero:
    mov VCOLOR_SIZE, 0
label_color_stack_popn_done:
    f_popa
    ret 2
p_color_stack_popn ENDP


p_color_stack_push PROC
    f_pusha

    mov bp, sp
    mov ax, VCOLOR_SIZE
    mov bx, ax
    mov dx, 5
    mul dx
    mov di, ax

    mov ax, [bp+24] ; x(col)
    mov [VCOLOR_STACK+di], al
    mov ax, [bp+22] 
    mov [VCOLOR_STACK+di+1], al
    mov ax, [bp+20] ; w 
    mov [VCOLOR_STACK+di+2], al
    mov ax, [bp+18] ; h
    mov [VCOLOR_STACK+di+3], al
    mov ax, [bp+16] ; color
    mov [VCOLOR_STACK+di+4], al
    
    inc bx
    mov VCOLOR_SIZE, bx

    f_popa
    ret 10
p_color_stack_push ENDP

p_render_color_stack PROC
    f_pusha
    mov cx, VCOLOR_SIZE
    cmp cx, 0
    je label_color_render_done
    mov si, 0 
    label_color_render_loop:
        xor ax,ax
        mov al, [VCOLOR_STACK+si]
        push ax
        mov al, [VCOLOR_STACK+si+1]
        push ax
        mov al, [VCOLOR_STACK+si+2]
        push ax
        mov al, [VCOLOR_STACK+si+3]
        push ax
        mov al, [VCOLOR_STACK+si+4]
        push ax
        call p_rect_set_color 
        add si, 5
        loop label_color_render_loop
label_color_render_done:
    f_color_set 79, 24, 77h
    f_popa
    ret
p_render_color_stack ENDP

;description
p_vbuffer_stack_pop PROC
    push ax
    mov ax, VBUFFER_STACK_SIZE
    dec ax
    mov VBUFFER_STACK_SIZE, ax
    call p_vbuffer_stack_flush_full
    pop ax
    ret
p_vbuffer_stack_pop ENDP


p_vbuffer_stack_popn PROC
    f_pusha
    mov bp, sp
    mov bx, [bp+16] 

    mov ax, VBUFFER_STACK_SIZE
    cmp ax, bx
    jl label_vbuffer_stack_popn_zero 
    sub ax, bx
    mov VBUFFER_STACK_SIZE, ax
    jmp label_vbuffer_stack_popn_done
label_vbuffer_stack_popn_zero:
    mov VBUFFER_STACK_SIZE, 0
label_vbuffer_stack_popn_done:
    call p_vbuffer_stack_flush_full
    f_popa
    ret 2
p_vbuffer_stack_popn ENDP

; f_rect_strcpy(dest, src, x1, y1, w1, h1, x2, y2, w2, h2)
; x, y is pos in vbuffer
; params (src, x, y, w, h)



p_vbuffer_stack_push PROC
    f_pusha

    mov bp, sp
    mov ax, VBUFFER_STACK_SIZE
    mov bx, ax
    mov dx, 6
    mul dx
    mov di, ax

    mov ax, [bp+22] ; x
    mov byte ptr [VBUFFER_STACK+di], al
    mov ax, [bp+20] ; y 
    mov byte ptr [VBUFFER_STACK+di+1], al
    mov ax, [bp+18] ; w
    mov byte ptr [VBUFFER_STACK+di+2], al
    mov ax, [bp+16] ; h
    mov byte ptr [VBUFFER_STACK+di+3], al
    mov ax, [bp+24] ; src_offset
    mov [VBUFFER_STACK+di+4], ax
    
    inc bx
    mov VBUFFER_STACK_SIZE, bx

    f_popa
    ret 10
p_vbuffer_stack_push ENDP

; flush the top of the vbuffer_stack to vbuffer
; params () -> void



p_vbuffer_stack_flush_full PROC
    f_pusha
    call p_vbuffer_clear

    mov cx, VBUFFER_STACK_SIZE
    cmp cx, 0
    je label_vbuffer_stack_flush_full_done
    mov si, 0 
label_vbuffer_stack_flush_full_loop:
    push offset VBUFFER ; dest
    mov ax, [VBUFFER_STACK+si+4] ; src
    push ax
    xor ax,ax
    mov al, byte ptr [VBUFFER_STACK+si] ; x1
    push ax
    mov al, byte ptr [VBUFFER_STACK+si+1] ; y1
    push ax
    push 80d ; w1
    push 25d ; h1
    push 0 ; x2
    push 0 ; y2
    mov al, byte ptr [VBUFFER_STACK+si+2] ; w2
    push ax
    mov al, byte ptr [VBUFFER_STACK+si+3] ; w3
    push ax
    call p_rect_strcpy
    add si, 6
    loop label_vbuffer_stack_flush_full_loop

label_vbuffer_stack_flush_full_done:
    f_popa
    ret
p_vbuffer_stack_flush_full ENDP

p_vbuffer_stack_flush PROC
    f_pusha

    mov ax, VBUFFER_STACK_SIZE
    cmp ax, 0
    je label_flush_vbuffer_empty 
    dec ax
    mov bx, ax
    mov dx, 6
    mul dx
    mov si, ax
    
    push offset VBUFFER ; dest
    mov ax, [VBUFFER_STACK+si+4] ; src
    push ax
    xor ax,ax
    mov al, byte ptr [VBUFFER_STACK+si] ; x1
    push ax
    mov al, byte ptr [VBUFFER_STACK+si+1] ; y1
    push ax
    push 80d ; w1
    push 25d ; h1
    push 0 ; x2
    push 0 ; y2
    mov al, byte ptr [VBUFFER_STACK+si+2] ; w2
    push ax
    mov al, byte ptr [VBUFFER_STACK+si+3] ; w3
    push ax
    call p_rect_strcpy
    jmp label_flush_vbuffer_done

label_flush_vbuffer_empty:
    call p_vbuffer_clear
    
label_flush_vbuffer_done:
    f_popa
    ret
p_vbuffer_stack_flush ENDP

p_vbuffer_clear proc
    push cx
    push si
    mov cx, 1999
    mov si, 0
label_flush_vbuffer_empty_loop:
    mov byte ptr [VBUFFER+si], ' '
    inc si
    loop label_flush_vbuffer_empty_loop
    pop si
    pop cx
    ret
p_vbuffer_clear endp

; copies a rect area from src to dest 
; dest1, src2
; params (dest, src, x1, y1, w1, h1, x2, y2, w2, h2)
; params (dest +34, src +32, x1 +30, y1 +28, w1 +26, h1 +24, x2 +22, y2 +20, w2 +18, h2 +16)
p_rect_strcpy PROC
    f_pusha
    mov bp, sp
    mov ax, [bp+28]
    mov bx, [bp+26] 
    mul bx
    add ax, [bp+30] ; offset = (y1 * w1) + x1
    add ax, [bp+34]
    mov di, ax ; dest

    mov ax, [bp+20]
    mov bx, [bp+18] 
    mul bx
    add ax, [bp+22] ; offset = (y2 * w2) + x2
    add ax, [bp+32]
    mov si, ax ; src

    mov ax, [bp+26] ; w1 (dest)
    mov bx, [bp+18] ; w2 (src)
    
    mov cx, [bp+16]
label_strcpy_rect_yloop:
    
    f_strcpy di, si, bx
    add di, ax
    add si, bx
    loop label_strcpy_rect_yloop

    f_popa
    ret 20d
p_rect_strcpy ENDP

p_strcpy PROC
    f_pusha
    mov bp, sp
    mov bx, [bp+20]
    mov ax, [bp+18]
    mov si, ax
    mov di, bx
    mov cx, [bp+16]

    label_owstr_OVERWRITE:
        mov al, [si]
        mov [di], al
        inc si
        inc di
    loop label_owstr_OVERWRITE
    f_popa
    ret 6
p_strcpy ENDP

;params (x +24, y +22, w +20, h +18, color +16)
p_rect_set_color PROC
    f_pusha
    mov bp, sp
    mov ax, [bp+24] ; x(col)
    mov bx, [bp+22] 
    mov si, bx      ; y(row)
    mov bx, [bp+20] ; w 
    mov cx, [bp+18] ; h
    mov dx, [bp+16] ; color
    label_set_color_rect_yloop:
        f_owcolor si, ax, bx, dx
        inc si
        loop label_set_color_rect_yloop
    f_popa
    ret 10
p_rect_set_color ENDP

; overwrites single video buffer color
; params(w ROW, w COL, w COLOR) -> void
p_color_set PROC
    f_pusha
    mov bp, sp

    mov ax, 0B800h      ; video memory segment
    mov es, ax

    mov bx, [bp+20]
    mov ax, bx
    mov cx, 80
    mul cx
    mov dx, [bp+18]
    add ax, dx
    shl ax, 1
    mov di, ax
    mov bx, [bp+16]
    cmp bh, 0
    jne label_color_set_char

    mov byte ptr es:[di+1], bl
    jmp label_color_set_done

label_color_set_char:
    mov es:[di], bx
label_color_set_done:
    f_popa
    ret 6
p_color_set ENDP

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
    call p_vbuffer_stack_flush 
    call p_draw_vbuffer
    mov ax, VAR_SEL_IDX
    f_owcolor ax, 0, 80, 3Eh ; selection
    call p_render_color_stack
    
    mov dx, word ptr VAR_CURSOR_COLOR
    mov cl, VAR_CURSOR_ENABLED
    cmp cl, 1
    jl label_display_gui_done ; 0
    je label_display_gui_cursor_single ; 1

label_display_gui_cursor_rect:
    xor dh, dh
    f_rect_set_color VAR_CURSOR_X,VAR_CURSOR_Y,VAR_CURSOR_W,VAR_CURSOR_H,dx
    jmp label_display_gui_done
label_display_gui_cursor_single:
    f_color_set VAR_CURSOR_X,VAR_CURSOR_Y,dx
    
label_display_gui_done:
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

;description
p_reset_login PROC
    f_pusha
    mov al, VAR_GUI_LANDING_SEL
    cmp al, 0
    je label_reset_login_login
label_reset_login_signup:
    f_strcpy_offset GUI_LOGIN_HEADER, GUI_LOGIN_MODE_SIGNUP, 18
    jmp label_reset_login_main
label_reset_login_login:
    f_strcpy_offset GUI_LOGIN_HEADER, GUI_LOGIN_MODE_LOGIN, 18
label_reset_login_main:
    mov cx, 32d
    mov si, 0
label_reset_login_loop:
    mov [INPUT_USER+si], ' '
    mov [INPUT_PWD+si], ' '
    mov [DISPLAY_PWD+si], ' '
    mov [LOGIN_ERR+si], ' '
    inc si 
    loop label_reset_login_loop

    mov [VAR_LOGIN_FOCUS], 0
    mov [INPUT_USER_SIZE], 0
    mov [INPUT_PWD_SIZE], 0
    f_popa
    ret
p_reset_login ENDP

;description

p_login_splash_ascii proc
    push ax
    push di
    mov di, dx
    mov ax, [di]
    cmp ax, 32
    jge label_ascii_proc_end_pop
    inc ax
    mov [di], ax
    pop di
    mov ax, VAR_CURSOR_X 
    inc ax 
    mov VAR_CURSOR_X, ax
    pop ax

    mov [si], al
    inc si

    mov al, VAR_LOGIN_FOCUS
    cmp al, 0
    je label_ascii_proc_end
    mov byte ptr [di], '*'
    inc di 
    jmp label_ascii_proc_end
label_ascii_proc_end_pop:
    pop di
    pop ax
label_ascii_proc_end:
    ret
p_login_splash_ascii endp

p_login_splash_bsp proc 
    push di
    mov di, dx
    mov ax, [di]
    cmp ax, 1
    jl label_bsp_proc_end_pop
    dec ax
    mov [di], ax
    pop di
    

    mov ax, VAR_CURSOR_X 
    dec ax
    mov VAR_CURSOR_X, ax
    

    dec si
    mov byte ptr [si], ' '

    mov al, VAR_LOGIN_FOCUS
    cmp al, 0
    je label_bsp_proc_end
    dec di
    mov byte ptr [di], ' '
    jmp label_bsp_proc_end    
label_bsp_proc_end_pop:
    pop di
label_bsp_proc_end:
    ret
p_login_splash_bsp endp

p_login_splash_input_user proc
    mov ax, INPUT_USER_SIZE
    mov dx, ax
    add ax, GUI_LOGIN_X+3
    f_set_cursor_pos 1, ax, GUI_LOGIN_Y+3
    lea ax, INPUT_USER
    add ax, dx  
    mov si, ax
    lea dx, INPUT_USER_SIZE
    ret
p_login_splash_input_user endp 


p_login_splash_input_pass proc
    mov ax, INPUT_PWD_SIZE
    mov dx, ax
    add ax, GUI_LOGIN_X+3
    f_set_cursor_pos 1, ax, GUI_LOGIN_Y+5
    lea ax, INPUT_PWD
    add ax, dx  
    mov si, ax
    lea ax, DISPLAY_PWD
    add ax, dx  
    mov di, ax
    lea dx, INPUT_PWD_SIZE 
    ret
p_login_splash_input_pass endp

p_login_splash_push proc
    call p_reset_login
    f_vbuffer_stack_flush_push_offset LOGIN_KEYS, 0, 24, 76d, 1d
    f_vbuffer_stack_push_offset GUI_LOGIN, GUI_LOGIN_X, GUI_LOGIN_Y, GUI_LOGIN_W, GUI_LOGIN_H
    f_color_stack_push GUI_LOGIN_X+1, GUI_LOGIN_Y+1, GUI_LOGIN_W, GUI_LOGIN_H, 00h ; shadow
    f_color_stack_push GUI_LOGIN_X,   GUI_LOGIN_Y,   GUI_LOGIN_W, GUI_LOGIN_H, 70h ; background
    f_color_stack_push GUI_LOGIN_X+2, GUI_LOGIN_Y+3, 34, 1, 1Fh ; user field 
    f_color_stack_push GUI_LOGIN_X+2, GUI_LOGIN_Y+5, 34, 1, 1Fh ; pass field
    f_color_stack_push GUI_LOGIN_X+2, GUI_LOGIN_Y+6, 34, 1, 74h ; err msg
    
    f_color_stack_push 27, 24, 3, 1, 74h  ; hotkeys 
    f_color_stack_push 41, 24, 5, 1, 74h  ; hotkeys
    ret
p_login_splash_push endp

p_login_splash_pop PROC
    f_vbuffer_stack_popn 2
    f_vbuffer_stack_flush
    f_color_stack_popn 7
    
    ret    
p_login_splash_pop ENDP


p_login_splash PROC
    call p_login_splash_push
    mov word ptr [VAR_CURSOR_COLOR], 9F5fh

label_login_splash_init:
    mov VAR_LOGIN_FOCUS, 0

label_login_splash_main_loop: 
    mov al, VAR_LOGIN_FOCUS
    cmp al, 1
    je label_login_splash_input_pass 

label_login_splash_input_user:
    call p_login_splash_input_user
    jmp label_login_splash_update

label_login_splash_input_pass:
    call p_login_splash_input_pass
    jmp label_login_splash_update

label_login_splash_submit:
    mov byte ptr [VAR_CURSOR_ENABLED], 0
    f_strcpy_offset LOGIN_ERR, MSG_LOGIN_FAILED, 32 
    jmp label_login_splash_init;

label_login_splash_update:
    call p_display_gui

label_login_splash_input:
    call p_check_keyevent
    jz label_login_splash_input
    
    call p_read_keyevent 
    cmp ah, 01h ; esc
    je label_login_splash_key_esc
    cmp ah, 1Ch ; enter
    je label_login_splash_key_enter
    cmp ah, 0Eh ; backspace
    je label_login_splash_key_bsp
    cmp ah, 48h ; up
    je label_login_splash_input_user
    cmp ah, 50h ; down
    je label_login_splash_input_pass
    cmp al, 20h
    jl label_login_splash_input
    cmp al, 7Eh
    jg label_login_splash_input

label_login_splash_key_ascii:
    call p_login_splash_ascii
    jmp label_login_splash_update

label_login_splash_key_bsp:
    call p_login_splash_bsp
    jmp label_login_splash_update

label_login_splash_key_enter:
    mov al, VAR_LOGIN_FOCUS
    inc al
    mov VAR_LOGIN_FOCUS, al
    cmp al, 1
    je label_login_splash_input_pass
    jg label_login_splash_submit
label_login_splash_key_esc:
    mov byte ptr [VAR_CURSOR_ENABLED], 0

    call p_login_splash_pop
    ret
p_login_splash ENDP




p_gui_landing_push PROC
    f_color_stack_push 0, 0, 80, 1, 70h
    f_color_stack_push 0, 24, 80, 1, 70h
    f_vbuffer_stack_flush_push GUI_LANDING, GUI_LANDING_X, GUI_LANDING_Y, GUI_LANDING_W, GUI_LANDING_H
    f_color_stack_push GUI_LANDING_X, GUI_LANDING_Y, GUI_LANDING_W, GUI_LANDING_H, 10h
    f_color_stack_push GUI_LANDING_X, GUI_LANDING_Y, 32, 1, CYAN_W
    f_color_stack_push GUI_LANDING_X, GUI_LANDING_Y+4, 32, 1, GREEN_W
    
    ret    
p_gui_landing_push ENDP

p_gui_list proc
    ret
    label_gui_list_key_up:
        mov ax, VAR_SEL_IDX
        sub ax, 1
        cmp ax, 24
        f_clamp ax, CONST_SEL_MIN, CONST_SEL_MAX
        mov VAR_SEL_IDX, ax
        
        jmp update_scr
    label_gui_list_key_down:
    
        mov ax, VAR_SEL_IDX
        add ax, 1
        f_clamp ax, CONST_SEL_MIN, CONST_SEL_MAX
        mov VAR_SEL_IDX, ax
        jmp update_scr
    ret
p_gui_list endp

main:
    mov ax, @data
    mov ds, ax

    call p_gui_landing_push
    call p_display_gui
    push 0
    push GUI_LANDING_Y
main_reset:
    pop ax
    f_set_cursor_state 2, GUI_LANDING_X, ax, 32d, 1d, GRAY_BLK
    pop ax
    mov VAR_GUI_LANDING_SEL, al
update_scr:
    call p_display_gui
main_loop:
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
    cmp ah, 1Ch ; enter
    je key_enter
    
    cmp ah, 01h ; esc
    je key_escape

    jmp update_scr
key_left:
    jmp update_scr
key_right:
    jmp update_scr
key_up:
    mov VAR_GUI_LANDING_SEL, 0
    mov VAR_CURSOR_Y, GUI_LANDING_Y
    jmp update_scr
key_down:
    mov VAR_GUI_LANDING_SEL, 1
    mov VAR_CURSOR_Y, GUI_LANDING_Y+4
    jmp update_scr
key_enter:
    xor ax,ax
    mov al, VAR_GUI_LANDING_SEL
    push ax
    push VAR_CURSOR_Y
    call p_login_splash
    jmp main_reset



key_escape:
    f_print MSG_EXIT
    ; f_print MSG_PWD
    int 27h

end main