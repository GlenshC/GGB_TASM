; ----------------------------------------------------------------- ;
; File: glib_asm.asm                                                ;
; Copyright (c) 2025 Glenshayne G. Belarmino                        ;
; Licensed under the MIT License.                                   ;
; See LICENSE file in the project root for full license details.    ;
; ----------------------------------------------------------------- ;

; ----------------------------------------------------------------------------------------- ;
; INDEX OF CONTENTS                                                                         ;
; A. Library Function and macro overiews                                        (Line  17)  ;
; B. EXAMPLE USAGE                                                              (Line  71)  ;
; C. TEMPLATE CODE                                                              (Line 116)  ;
; D. LIBARY FUNCTIONS                                                           (Line 156)  ;
;                                                                                           ;  
; ----------------------------------------------------------------------------------------- ;

; ----------------------------------------------------------------------------------------- ;
; A. FUNCTION AND MACRO OVERVIEW                                                            ;
; FOR DETAILS CHECK THE FUNCTION DEFINITIONS                                                ;
; ----------------------------------------------------------------------------------------- ;


; A.1 LEGEND

; func_name(params) -> register_return


; A.2 FUNCTIONS

; p_itoa(word number, word* buffer, word* out_size)
; p_atoi(word buffer) -> AX
; p_clear_src()
; p_strcpy(word* dest, word* src, word n)
; p_owcolor(word row, word col, word count, byte color)


; A.3 MACROS

; // KEYWORD HELPERS (MY LIBRARY RELIES ON THIS GOAT)

; f_pusha()
; f_popa()

; // I/O macros

; f_print(str)
; f_printr(offset str)
; f_putc(char) 
; f_getc(out_char)
; f_getchar() -> al
; f_getline(input_var) -> ax
; f_input(prompt, input_var)

; // MACRO FUNCTION HELPERS

; f_itoa(number, buffer, out_size)
; f_atoi(buffer)
; f_owcolor(dest, src, n)
; f_strcpy(row, col, count, color)

; // TERMINAL COLORS (this is the ass way to do, use p_owcolor instead)

; f_set_color()
; f_set_color()
; f_set_colorn()
; f_reset()




; ----------------------------------------------------------------------------------------- ;
; B. EXAMPLE USAGE                                                                          ;
; ----------------------------------------------------------------------------------------- ;

; B.1 macro example usage:
main:
   mov ax, @data
   mov ds, ax
   f_print myString
   f_printr offset myString
   f_itoa 13, arr, size_var
   f_print arr

   int 27h
end main


; B.2 functions example usage 1:
main:
   mov ax, @data
   mov ds, ax

   push offset myString
   push offset otherString
   push 5
   call p_strcpy
   f_print myString

   int 27h
end main


; B.3 function example usage 2 using macro functions helper:
main:
   mov ax, @data
   mov ds, ax

   f_strcpy myString, otherString, 5
   f_print myString

   int 27h
end main



; ----------------------------------------------------------------------------------------- ;
; C. TEMPLATE CODE STARTS HERE                                                              ;
; ----------------------------------------------------------------------------------------- ;

.286
.model small
.stack 100h
.DATA
; insert variables here under .DATA
COLOR_BG EQU 01Eh

ExConstants EQU 10h ; EQU is like #define in c, this variable cannot be modified

ExByteVariable0 db 10 ; db means define byte, can be modified
ExByteVariable1 db ? ; ? means unknown value
ExByteArray0 db "Byte Array$" ; '$' is a string/null terminator, without it functions will go out of bounds
ExByteArray1 db 1,2,3,4
ExByteArray2 db 13 dup (?) ; defines 13 byte variables

ExWordVariable0 dw 20 ; dw means define word, can be modified
ExWordVariable1 dw ? ; dw means define word, can be modified
ExWordArray0 dw 1,2,3,4,5
ExWordArray1 dw "WORD ARRAY$"
ExWordArray2 dw 12 dup (?) ; defines 12 word variables

.CODE
; insert functions and macros here under .CODE

; main function
main:
    mov ax, @data
    mov ds, ax

    ; insert your code here after moving ax to ds
end main

; TEMPLATE CODE ENDS HERE -------------------------------- ;



; ----------------------------------------------------------------------------------------- ;
; D. LIBRARY STARTS HERE                                                                    ;
; ----------------------------------------------------------------------------------------- ;

; prints a string
f_print MACRO string
    mov ah, 09h
    lea dx, string
    int 21h
ENDM

; print string using offset of the variable
f_printr MACRO offset_of_var
    mov ah, 09h
    mov dx, offset_of_var
    int 21h
ENDM


; get character and store to out_char
f_getc MACRO out_char
    mov ah, 01h
    int 21h
    mov out_char,al
ENDM

; gets a character and store to al
f_getchar MACRO
    mov ah, 01h
    int 21h
ENDM

; prints single character
f_putc MACRO character
    mov ah, 02h
    mov dl, character
    int 21h
ENDM

; get input string
; AX will contain the size with out CRLF
f_getline MACRO buffer
    mov ah, 3fh
    mov bx, 0
    mov cx, 50
    lea dx, buffer
    int 21h 

    sub ax, 2
    mov si, ax
    mov [buffer - si], '$'
ENDM

; input with prompt(out), and buffer(in)
; kinda like python print()
f_input MACRO prompt, buffer
    fprint prompt
    f_getline buffer
ENDM

; macro for overwrite color
f_owcolor MACRO row, col, count, color 
    push row
    push col
    push count
    push color
    call p_owcolor
ENDM

; macro for strcpy
f_strcpy MACRO dest, src, n 
    push dest
    push src
    push n
    call p_strcpy
ENDM

; macro for p_atoi
f_atoi MACRO buffer
    push offset buffer
    call p_atoi
ENDM

; macro for p_itoa
f_itoa MACRO number, buffer, out_size
    push number
    push offset buffer
    push offset out_size
    call p_itoa
ENDM

; sets color to print
f_set_color MACRO color
    f_set_colorc color, 100d
ENDM

; SET COLOR WITH COUNT to print
f_set_colorc MACRO color, count
    push ax
    push bx
    push cx
    mov ah, 09h
    mov bl, color
    mov cx, count
    int 10h
    pop cx
    pop bx
    pop ax
ENDM

; sets color to print to all black
f_reset MACRO 
    f_set_color 00h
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

; FUNCTIONS ------------------------------

; converts integers to byte array
; params(w IntNumber, w* Buffer)
; inputs:   ax = number to convert
;           dx = pointer to buffer to store the converted
; return    cx = contains how many bytes was written to buffer
p_itoa PROC
    push ax 
    push bx ;0
    push si ;4
    push di ;6
    push dx ;2

    mov si, dx ; buffer

itoa_conv_loop:
    xor dx, dx
    mov bx, 10d
    div bx

    add dx, '0' ; x + '0'
    mov byte ptr [si], dl
    inc si

    cmp ax, 0
    jg itoa_conv_loop
itoa_conv_endloop:
    mov cx, si
    pop dx
    push dx
    sub cx, dx ; cx has the count

    mov byte ptr [si], '$'
    dec si
    mov di, dx
itoa_reverse_str:
    mov ah, [di]
    mov al, [si]
    xor ah, al
    xor al, ah
    xor ah, al
    mov [di], ah
    mov [si], al
    
    inc di
    dec si
    cmp di, si
    jl itoa_reverse_str
itoa_conv_done:
    pop dx ;2
    pop di ;6
    pop si ;4
    pop bx ;0
    pop ax 
    ret
p_itoa ENDP

; converts byte array to number
; value returned to register ax
; inputs:  dx: pointer to buffer
; returns: ax: the converted number
p_atoi PROC
    push dx
    push cx ; 4
    push si ; 2

    mov si, dx
    mov dx, 0

atoi_conv_loop:
    mov cx, 0
    mov cl, [si]
    cmp cl, '$'
    je atoi_conv_done

    mov ax, dx
    sal ax, 2
    add ax, dx
    add ax, ax
    
    inc si
    
    sub cx, '0'
    add ax, cx
    mov dx, ax

    jmp atoi_conv_loop

atoi_conv_done:
    mov ax, dx
    
    pop si
    pop cx 
    pop dx
    ret
p_atoi ENDP

; clears src with color
; params() -> void
p_clear_scr PROC
    f_pusha
    mov ah, 06h     
    mov al, 0       
    mov bh, COLOR_BG ; change color here 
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



; copies n bytes from src to dest
; params(w DEST, w SRC, w N_BYTES_TO_WRITE) -> void
p_strcpy PROC
    f_pusha
    mov bp, sp
    mov bx, [bp+20]
    mov ax, [bp+18]
    mov si, ax
    mov di, bx
    mov cx, [bp+16]

    p_owstr_OVERWRITE:
        mov al, [si]
        cmp al, '$'
        je label_strcpy_end
        mov [di], al
        inc si
        inc di
    loop p_owstr_OVERWRITE
label_strcpy_end:
    f_popa
    ret 6
p_strcpy ENDP


; inputs:   di = pointer to destination buffer
;           si = pointer to source buffer
;           n  = number of elements to copy
p_strncpy_s PROC
    push ax 
    push si 
    push di 
    push cx 
    ; cx = n
    p_owstr_OVERWRITE:
        mov al, [si] ; si = src
        cmp al, '$'
        je label_strncpy_end
        mov [di], al ; di = dest
        inc si
        inc di
    loop p_owstr_OVERWRITE
label_strncpy_end:
    pop cx
    pop di 
    pop si 
    pop ax 
    ret 6
p_strncpy_s ENDP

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

; check for key events
; zf -> 0 = no key, 1 = key available for reading
p_key_check_event PROC
    mov ah, 1h
    int 16h
    ret    
p_key_check_event ENDP

; reads and clear key event
; () -> al: ascii, ah: scan_code
p_key_read_event PROC
    mov ah, 0h
    int 16h
    ret    
p_key_read_event ENDP

; returns shift flags
; () -> al: shift_flags
p_key_get_sflags PROC
    mov ah, 2h
    int 16h
    ret
p_key_get_sflags ENDP

main:
    int 27h
end main