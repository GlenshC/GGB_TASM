; TITLE         : Max Mingkrapen's Food Ordering System
; DATE          : DECEMBER 13, 2025
; DESCRIPTION   : This program is a console-based food ordering system 
;                 that  extends  a  login   and  registration  module. 
;                 Its purpose is to allow  authenticated users to view 
;                 a food menu, manage items,  and place orders through 
;                 a checkout cart. The system supports adding, editing,
;                 and   deleting  menu  items,  cart  management  with 
;                 automatic  total  updates,  input validation, screen 
;                 clearing between sections, colored output for better 
;                 usability.
;
; NOTABLE FACTS :
;                 * Custom Built Stack based GUI Library by yours truly
;                 * Authentic GUI feel, by making the GUI Interactable
;                   with keyboard ARROWS, Enter, Delete
;                 * strtok, strcpy, file handling (reading only via AUTHLIST.dat and FOODLIST.dat)
;                 * Zero AI usage (Dean Sta Romana would be proud)
;                 * If Sir Ugang reads this, he should definitely show this to
;                   the legend, the goat, Dean herself (I kinda failed on DSA finals)
;
; PROGRAMMER    : BELARMINO, GLENSHAYNE G.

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

ARROW_UP    EQU  1Eh
ARROW_DOWN  EQU  1Fh
ARROW_RIGHT EQU  10h
ARROW_LEFT  EQU  11h

MSG_EXIT db CRLF,"Exit$"

VAR_SAVE_ITEM_FILENAME db 'FOODLIST.dat', 0
VAR_SAVE_AUTH_FILENAME db 'AUTHLIST.dat', 0
VAR_FILE_HANDLE_READ dw 0
VAR_FILE_HANDLE_WRITE dw 0

VAR_LOGIN_FOCUS db 0 ; 0=user,1=password
VAR_CURSOR_ENABLED db 0
VAR_CURSOR_COLOR db '_', 9Fh
VAR_CURSOR_Y dw 10
VAR_CURSOR_X dw 24
VAR_CURSOR_W dw 1
VAR_CURSOR_H dw 1
VAR_KEYLISTENER_COLOR db 11h
VAR_SEL_IDX dw 1
VAR_DATA_LIST_INDEX dw 0
VAR_GUI_LIST_INDEX dw 0


; 23, 10
VBUFFER db 1999 dup (' ')
VBUFFER_END db '$'

; @DONE add stacked window where the top gets copied everytime to the vbuffer
VBUFFER_STACK dw 30 dup (0) ; (x,y),(w,h),(addr_var) 3 word ; 10 window
VBUFFER_STACK_SIZE dw 0

VCOLOR_STACK db 200 dup (0) ; up to 40 color stack ; x,y,w,h,color
VCOLOR_SIZE dw 0

SHADING_UH EQU 0DFh
SHADING_BH EQU 0DCh
SHADING_S EQU 0DBh

STRTOK_CURTOK dw 0
TOKEN_DELIMITERS db ',', 0
tempChar db ?
TOKEN_BUFFER db 512 dup ('$')
TEMP_BUFFER db 512 dup ('$')

; 32x4
GUI_LANDING_X EQU 23D
GUI_LANDING_Y EQU 8d
GUI_LANDING_W EQU 32d
GUI_LANDING_LOGIN_BTN db 13 dup (' '), "Log in", 13 dup (' ')
GUI_LANDING_SIGNUP_BTN db 13 dup (' '), "Sign Up", 12 dup (' ')
VAR_GUI_LANDING_SEL db 0

GUI_ITEM_PAD_OUT EQU 2 dup (' ') ; 2
GUI_ITEM_PAD_IN EQU GUI_ITEM_PAD_OUT, BORDER_V, GUI_ITEM_PAD_OUT ; 5


I_NUM_SIZE   EQU 4
I_NAME_SIZE  EQU 40
I_PRICE_SIZE EQU 5
I_CATEG_SIZE EQU 12


DATA_ITEM struc
    m_dat_name  db I_NAME_SIZE  dup (0)
    m_dat_price db I_PRICE_SIZE dup (0)
    m_dat_categ db I_CATEG_SIZE dup (0)
DATA_ITEM ends

AUTH_ITEM struc
    m_auth_user  db 32 dup (0)
    m_auth_pass  db 32 dup (0)
AUTH_ITEM ends

GUI_ITEM struc
                db GUI_ITEM_PAD_OUT 
    m_gui_num   db I_NUM_SIZE dup (0),  GUI_ITEM_PAD_IN
    m_gui_name  db I_NAME_SIZE dup (0),  GUI_ITEM_PAD_IN
    m_gui_price db I_PRICE_SIZE dup (0), GUI_ITEM_PAD_IN
    m_gui_categ db I_CATEG_SIZE dup (0), GUI_ITEM_PAD_OUT 
GUI_ITEM ends

CART_ITEM struc
    m_cart_id   dw 100
    m_cart_qty  dw 0
CART_ITEM ends

DATA_ITEM_ARRAY_SIZE dw 0
DATA_ITEM_ARRAY DATA_ITEM 100 dup (<>)  ; slot 100 is empty
EMPTY_DATA_ITEM DATA_ITEM <>

; BUFFER
CART_SIZE dw 0
CART_LIST CART_ITEM 21 dup (<>) ; the real shit
EMPTY_CART_ITEM CART_ITEM <>
CART_ITEM_ARRAY DATA_ITEM 22 dup (<>) ; buffer 
CART_TOTAL dw 0
CART_TOTAL_HEADER db 'TOTAL'

AUTH_ITEM_ARRAY_SIZE dw 0
AUTH_ITEM_ARRAY AUTH_ITEM 10 dup (<>) 


GUI_VIEW_LIST_X EQU 0
GUI_VIEW_LIST_Y EQU 0
GUI_VIEW_LIST_W EQU 80
GUI_VIEW_LIST_H EQU 25
PAD_CONST EQU 2
GUI_VIEW_LIST   db 27 dup (' '), "GGB's Food Ordering System", 27 dup (' ')
                db "     #  ", BORDER_V ; 2+2+2 = 6+1
                db "  Name", I_NAME_SIZE-2 dup (' '), BORDER_V ; 2+42+2 = 46+1
                db "  Price  ", BORDER_V ; 2+5+2 = 9+1
                db "    Category    " ; 2+12+2 = 16
GUI_ITEM_ARRAY  GUI_ITEM 22 dup (<>)
GUI_VIEW_HOTKEYS    db 2 dup (' ')
                    db "RET-BUY", PAD_CONST dup (' ')
                    db 'F2-CART', PAD_CONST dup (' ')
                    db 'F3-EDIT', PAD_CONST dup (' ')
                    db 'F4-ADD', PAD_CONST dup (' ')
                    db 'DEL-DEL', PAD_CONST dup (' ')
                    db ARROW_UP, ARROW_DOWN, "-MOV", PAD_CONST dup (' ')
                    db ARROW_LEFT, ARROW_RIGHT, "-QTY: " 
GUI_QUANTITY        db 2 dup (' '), 10 dup (' '), '#'
GUI_SELIDX          db 4 dup (' '), '$'
VAR_GUI_LIST_QTY dw 1

GUI_LIST_HOTKEYS    db 2 dup (' ')
                    db "RET-BUY", PAD_CONST dup (' ')
                    db 'F2-CART', PAD_CONST dup (' ')
                    db 'F3-EDIT', PAD_CONST dup (' ')
                    db 'F4-ADD', PAD_CONST dup (' ')
                    db 'DEL-DEL', PAD_CONST dup (' ')
                    db ARROW_UP, ARROW_DOWN, "-MOV", PAD_CONST dup (' ')
                    db ARROW_LEFT, ARROW_RIGHT, "-QTY: " 
                    db 2 dup (' '), 10 dup (' '), '#'
                    db 4 dup (' '), '$'

GUI_CART_HOTKEYS    db 2 dup (' ')
                    db "RET-CHECKOUT", PAD_CONST dup (' ')
                    db "F2-CART", PAD_CONST dup (' ')
                    db "DEL-DEL", PAD_CONST dup (' ')
                    db ARROW_UP, ARROW_DOWN, "-MOV", PAD_CONST dup (' ')
                    db ARROW_LEFT, ARROW_RIGHT, "-QTY" 
                    db 32 dup (' '), '$'
                    ; 2 + 12 + 2 + 7 + 2 + 7 + 2 + 6 + 2 + 6

GUI_EDIT_HOTKEYS    db 2 dup (' ')
                    db "ESC-EXIT", PAD_CONST dup (' ')
                    db "RET-NEXT", PAD_CONST dup (' ')
                    db ARROW_UP, ARROW_DOWN, "-MOV", PAD_CONST dup (' ') 
                    db 54 dup (' '), '$'

EMPTY_GUI_ITEM GUI_ITEM <>
GUI_VIEW_LIST_HEADER_MAIN   db 27 dup (' '), "GGB's Food Ordering System", 27 dup (' ')
                            db "     #  ", BORDER_V ; 2+2+2 = 6+1
                            db "  Name", I_NAME_SIZE-2 dup (' '), BORDER_V ; 2+42+2 = 46+1
                            db "  Price  ", BORDER_V ; 2+5+2 = 9+1
                            db "    Category    " ; 2+12+2 = 16
GUI_VIEW_LIST_HEADER_CART   db 23 dup (' '), "GGB's Checkout Cart (MAX 21 ITEMS)", 23 dup (' ')
                            db "     #  ", BORDER_V ; 2+2+2 = 6+1
                            db "  Name", I_NAME_SIZE-2 dup (' '), BORDER_V ; 2+42+2 = 46+1
                            db "   Qty.  ", BORDER_V ; 2+5+2 = 9+1
                            db "   Sub-Total    " ; 2+12+2 = 16


ASCII_ART_W EQU 80
ASCII_ART_H EQU 25
ASCII_ART_X EQU 0
ASCII_ART_Y EQU 0
ASCII_ART   db "PROGRAMMED BY: GLENSHAYNE G. BELARMINO", 42 dup (0), 11 dup (0)
            db ":~-._                                                 _.-~:", 21 dup (0)
            db ": :.~^o._        ________---------________        _.o^~.:.:", 21 dup (0)
            db " : ::.`?88booo~~~.::MAX MINGKRAPEN FOOD::..~~oood88P'.::.: ", 21 dup (0)
            db " :  ::: `?88P .:::....ORDERING SYSTEM..:::::. ?88P' :::. : ", 21 dup (0)
            db "  :  :::. `? .::.            . ...........:::. P' .:::. :  ", 21 dup (0)
            db "   :  :::   ... ..  ...       .. .::::......::.   :::. :   ", 21 dup (0)
            db "   `  :' .... ..  .:::::.     . ..:::::::....:::.  `: .'   ", 21 dup (0)
            db "    :..    ____:::::::::.  . . ....:::::::::____  ... :    ", 21 dup (0)
            db "   :... `:~    ^~-:::::..  .........:::::-~^    ~::.::::   ", 21 dup (0)
            db "   `.::. `\   (8)  \b:::..::.:.:::::::d/  (8)   /'.::::'   ", 21 dup (0)
            db "    ::::.  ~-._v    |b.::::::::::::::d|    v_.-~..:::::    ", 21 dup (0)
            db "    `.:::::... ~~^?888b..:::::::::::d888P^~...::::::::'    ", 21 dup (0)
            db "     `.::::::::::....~~~ .:::::::::~~~:::::::::::::::'     ", 21 dup (0)
            db "      `..:::::::::::   .   ....::::    ::::::::::::,'      ", 21 dup (0)
            db "        `. .:::::::    .      .::::.    ::::::::'.'        ", 21 dup (0)
            db "          `._ .:::    .        :::::.    :::::_.'          ", 21 dup (0)
            db "             `-. :    .        :::::      :,-'             ", 21 dup (0)
            db "                :.   :___     .:::___   .::                ", 21 dup (0)
            db "      ..--~~~~--:+::. ~~^?b..:::dP^~~.::++:--~~~~--..      ", 21 dup (0)
            db "        ___....--`+:::.    `~8~'    .:::+'--....___        ", 21 dup (0)
            db "      ~~   __..---`_=:: ___gd8bg___ :==_'---..__   ~~      ", 21 dup (0)
            db "       -~~~  _.--~~`-.~~~~~~~~~~~~~~~,-' ~~--._ ~~~-       ", 21 dup (0)
            db "          -~~            ~~~~~~~~~   _     _  ~~-          ", 10 dup (0)
            db '  RET-SELECT ', ARROW_UP, ARROW_DOWN, '-MOV', 32 dup (0), 'ASCII ART BY: ARMANDO FRAZAO $'
; @NOTE viewing checkout is the only time we calculate total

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
INPUT_USER          db 32 dup (0)
                    db 2 dup (0), BORDER_V
                    db BORDER_V, 1 dup (' '), "Password:", 26 dup (' '), BORDER_V
                    db BORDER_V, 2 dup (' ') 
DISPLAY_PWD         db 32 dup (0)
                    db 2 dup (' '), BORDER_V
                    db BORDER_V, 2 dup (' ') 
LOGIN_ERR           db 32 dup (' ')
                    db 2 dup (' '), BORDER_V
                    db BORDER_C_BL, 36 dup (BORDER_H), BORDER_C_BR, '$'
LOGIN_KEYS  db '  ESC-Exit', 6 dup (0), 'ENTER-Submit', 57 dup (0), '$'

GUI_MANAGE_W EQU 46d
GUI_MANAGE_H EQU 11d
GUI_MANAGE_X EQU 17d
GUI_MANAGE_Y EQU 6
GUI_MANAGE          db BORDER_C_TL, GUI_MANAGE_W-2 dup (BORDER_H), BORDER_C_TR          ;1
                    db BORDER_V
GUI_MANAGE_HEADER   db GUI_MANAGE_W-2 dup (' '), BORDER_V                               ;2
                    db BORDER_V, " Name:",  GUI_MANAGE_W-8 dup (' '), BORDER_V       ;3
                    db BORDER_V, 2 dup (0)
INPUT_NAME          db I_NAME_SIZE  dup (0) ;, GUI_MANAGE_W-I_NAME_SIZE-6 dup (0)
                    db 2 dup (0), BORDER_V                                              ;4
                    db BORDER_V, " Price:",    GUI_MANAGE_W-9 dup (' '), BORDER_V       ;5
                    db BORDER_V, 2 dup (0)                                              
INPUT_PRICE         db I_PRICE_SIZE dup (' '), GUI_MANAGE_W-I_PRICE_SIZE-6 dup (0)
                    db 2 dup (0), BORDER_V                                              ;6
                    db BORDER_V, " Category:", GUI_MANAGE_W-12 dup (' '), BORDER_V      ;7
                    db BORDER_V, 2 dup (0)
INPUT_CATEG         db I_CATEG_SIZE dup (' '), GUI_MANAGE_W-I_CATEG_SIZE-6 dup (0)
                    db 2 dup (0), BORDER_V                                              ;8
                    db BORDER_V, GUI_MANAGE_W-2 dup (0), BORDER_V ;9
                    db BORDER_V, GUI_MANAGE_W-22 dup (0), ' CONFIRM ', 2 DUP (0), ' CANCEL ',  1 DUP (0), BORDER_V ;9
                    db BORDER_C_BL, GUI_MANAGE_W-2 dup (BORDER_H), BORDER_C_BR, '$'     ;10

GUI_CHECKOUT_X EQU 22
GUI_CHECKOUT_Y EQU 9
GUI_CHECKOUT_W EQU 36
GUI_CHECKOUT_H EQU 5
GUI_CHECKOUT        db BORDER_C_TL, GUI_CHECKOUT_W-2 dup (BORDER_H), BORDER_C_TR
                    db BORDER_V,  GUI_CHECKOUT_W-2 dup (0), BORDER_V                    
                    db BORDER_V,  "   THANK YOU FOR YOUR PURCHASE!   ", BORDER_V                    
                    db BORDER_V,  GUI_CHECKOUT_W-2 dup (0), BORDER_V                    
                    db BORDER_C_BL, GUI_CHECKOUT_W-2 dup (BORDER_H), BORDER_C_BR, '$'     ;10


VAR_GUI_MANAGE_FOCUS db 0
VAR_GUI_MANAGE_MODE db 0
VAR_NUMBERS_ONLY db 0
INPUT_NAME_SIZE dw 0
INPUT_PRICE_SIZE dw 0
INPUT_CATEG_SIZE dw 0
GUI_MANAGE_HEADER_EDIT   db 17 dup (' '), "Edit Item", 18 dup (' ')
GUI_MANAGE_HEADER_CREATE db 16 dup (' '), "Create Item", 17 dup (' ')

ZERO_64 db 64 dup (0)
BLANK_64         db "                                "
BLANK_32         db "                                "
GUI_LOGIN_MODE_SIGNUP   db "Create an account "
GUI_LOGIN_MODE_LOGIN    db "      Log in      "
GUI_MANAGE_MODE_ADD     db "Add an item",  35 dup (0)
GUI_MANAGE_MODE_EDIT    db "Edit an item", 34 dup (0)
INPUT_USER_SIZE dw 0
INPUT_PWD_SIZE dw 0
INPUT_PWD db 32 dup (0)
MSG_LOGIN_WRONGPASS db "       Incorrect password.      "
MSG_LOGIN_FAILED    db "         Incorrect user.        "
MSG_LOGIN_SUCCESS   db "     Successfully logged in!    "
MSG_SIGNUP_SUCCESS  db "  Successfully created account. "
MSG_SIGNUP_FULL     db "  Database is full of accounts! "
MSG_SIGNUP_FAILED   db "     Account already exists!    "
;GUI_ITEM
LOGIN_STATUS db 0

MSG_PWD db CRLF,"PASSWORD: "
VOLATILE_BUFFER db 32 dup (0)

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






; =============================================================
; p_fopen: Opens 'filename' for reading.
; Inputs:  DX = Pointer to file name string
;          AL = Access mode
; Returns: AX = File Handle (if successful)
;          CF = 1 if error (Carry Flag)
; =============================================================
p_fopen PROC
    ; DOS Function 3Dh - Open File
    ; Entry:
    ;   AH = 3Dh
    ;   AL = 00h (Access Mode: Read Only)
    ;   DX = Pointer to ASCIIZ filename
    
    mov ah, 3Dh
    mov al, 00h            ; 0 = Read Only
    int 21h
    ret
p_fopen ENDP



; =============================================================
; p_cmpstrc: check if character al is in dx buffer.
; Inputs: DX = Pointer to string of delimiters (zero terminated)
;         AL = character to compare
; Returns: CF = 1 if al is a delimiter  
; =============================================================
p_cmpstrc proc
    push di

    mov di, dx
label_cmpstrc_loop:
    cmp byte ptr [di], 0
    je label_cmpstrc_no_match
    cmp al, [di]
    jz label_cmpstrc_match
    inc di
    jmp label_cmpstrc_loop
label_cmpstrc_no_match:
    ; inc al
    clc
    pop di
    ret
label_cmpstrc_match:
    stc
    pop di
    ret
p_cmpstrc endp

; Inputs:   DX = Pointer to string of delimiters (zero terminated)
;           SI = Pointer to buffer to tokenize
;           DI = Pointer to buffer to store token
; Returns:  AX = size of token
;           CF = 1 if no more tokens
; =============================================================
p_strtok proc
    push cx
    push si
    push di
    cmp si, 0
    jne label_strtok_new
label_strtok_load:
    mov si, [STRTOK_CURTOK]
    cmp byte ptr [si], '$'
    je label_strtok_eof ; SI eof
label_strtok_new:
    mov cx, di;
label_strtok_loop:
    mov al, byte ptr [si]
    mov byte ptr [di], al
    cmp al, '$'
    je label_strtok_done ; SI eof
    inc si

    call p_cmpstrc
    jc label_strtok_done ; delimiter match = end
    inc di
    jmp label_strtok_loop
    
label_strtok_eof:
    mov ax, 0
    stc
    jmp label_strtok_exit
label_strtok_done:
    mov ax, di
    sub ax, cx ; ax, size of di buffer
label_strtok_exit:
    mov [STRTOK_CURTOK], si
    mov byte ptr [di], '$'
    pop di
    pop si
    pop cx
    ret
p_strtok endp

; =============================================================
; p_freadline: Reads file byte-by-byte until a newline or EOF.
; Inputs: BX = File Handle
;         DI = Pointer to buffer to store text
;         CX = Buffer size
; Returns AX = Number of bytes read 
; =============================================================
p_freadline PROC
    push cx
    push dx
    push si
    push cx
    xor si,si
label_freadline_read_loop:
    pop cx
    push cx
    cmp si, cx
    jge label_freadline_done_reading
    ; DOS Function 3Fh - Read from file
    mov ah, 3Fh
    mov cx, 1              ; Read 1 byte at a time
    lea dx, tempChar       ; Store it in tempChar
    int 21h

    ; Check for End of File (AX = 0 means 0 bytes read)
    cmp ax, 0
    je  label_freadline_done_reading

    ; Check for Error (Carry Flag set)
    jc  label_freadline_done_reading

    ; Check if the character is a newline (CR = 13 or LF = 10)
    mov al, tempChar
    cmp al, 0Dh            ; Carriage Return
    je  label_freadline_done_reading
    cmp al, 0Ah            ; Line Feed
    je  label_freadline_read_loop          ; Skip LF, continue (or stop depending on logic)

    ; If it is a normal character, store it in the buffer
    mov [di], al
    inc di                 ; Move buffer pointer to next position
    inc si
    jmp label_freadline_read_loop          ; Repeat

label_freadline_done_reading:
    pop cx
    ; Terminate the string with '$' so DOS can print it later
    mov ax, si
    mov byte ptr [di], '$' 

    
    pop si
    pop dx
    pop cx
    ret
p_freadline ENDP

; converts integers to byte array
; params(w IntNumber, w* Buffer)
; inputs:   ax = number to convert
;           dx = pointer to buffer to store the converted
; return    cx = contains how many bytes was written to buffer
; p_itoa(ax num, dx [ptr buffer]): cx size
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
; p_atoi(dx [ptr buffer]): ax num
p_atoi PROC
    push dx
    push cx ; 4
    push si ; 2

    mov si, dx
    mov dx, 0
atoi_skip_whitespace_loop:
    cmp byte ptr [si], ' '
    je atoi_skip_whitespace_continue
    cmp byte ptr [si], 0
    je atoi_skip_whitespace_continue
    jmp atoi_conv_loop
atoi_skip_whitespace_continue:
    inc si
    jmp atoi_skip_whitespace_loop
atoi_conv_loop:
    mov cx, 0
    mov cl, [si]
    cmp cl, '$'
    je atoi_conv_done
    cmp cl, '0'
    jl atoi_conv_done
    cmp cl, '9'
    jg atoi_conv_done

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
    mov VBUFFER_END, '$'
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
    mov bx, [bp+20] ; dest
    mov ax, [bp+18] ; src
    mov si, ax
    mov di, bx
    mov cx, [bp+16] ; size

    p_owstr_OVERWRITE:
        mov al, [si]
        mov [di], al
        cmp al, '$'
        je label_strcpy_end
        inc si
        inc di
    loop p_owstr_OVERWRITE
label_strcpy_end:
    f_popa
    ret 6
p_strcpy ENDP

; p_strcpy_trim(): cx
p_strcpy_trim PROC
    push bp ; 10
    push di ; 8
    push si ; 6
    push dx ; 4
    push bx ; 2
    push ax ; 0

    mov bp, sp
    mov bx, [bp+18] ; dest
    mov ax, [bp+16] ; src
    mov si, ax
    mov di, bx
    mov cx, [bp+14] ; size

l_strcpy_trim_loop:
    mov al, [si]
    cmp al, ' '
    je l_strcpy_trim_loop_continue
    cmp al, 0
    je l_strcpy_trim_loop_continue
    jmp l_strcpy_ow_init
l_strcpy_trim_loop_continue:
    inc si
    loop l_strcpy_trim_loop
l_strcpy_ow_init:
    mov bx, 0
l_strcpy_ow:
    mov al, [si]
    mov [di], al
    cmp al, '$'
    je l_strcpy_end
    cmp al, 0
    je l_strcpy_end
    inc si
    inc di
    inc bx
    loop l_strcpy_ow

l_strcpy_end:
    mov cx, bx
    pop ax ; 0
    pop bx ; 2
    pop dx ; 4
    pop si ; 6
    pop di ; 8
    pop bp ; 10
    ret 6
p_strcpy_trim ENDP

; p_strcpyn(dest, src, size, dest_cap, CF: right_align)
p_strcpyn PROC
    f_pusha
l_strcpyn_init:
    mov bp, sp
    mov bx, [bp+22] ; dest
    mov ax, [bp+20] ; src
    mov si, ax
    mov di, bx
    mov cx, [bp+18] ; size
    mov dx, [bp+16] ; dest_cap
    jnc l_strcpyn_loop
    cmp ax, cx
    jle l_strcpyn_loop
    ; RIGHT ALIGN IF CF IS TRUE
    mov ax, dx
    sub ax, cx
    add di, ax     

l_strcpyn_loop:
    cmp dx, 0
    je l_strcpyn_end
    mov al, [si]
    mov [di], al
    cmp al, '$'
    je l_strcpyn_end
    dec dx
    inc si
    inc di
    loop l_strcpyn_loop
l_strcpyn_end:
    f_popa
    ret 8
p_strcpyn ENDP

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
    ; sel_idx selection highlight
    ; mov ax, VAR_SEL_IDX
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
    xor ax,ax
    mov al, VAR_KEYLISTENER_COLOR;
    f_color_set 79, 24, ax
    f_popa
    ret
p_display_gui ENDP

; clamp ax to be within bx and cx, bx<=ax<=cx
p_clamp PROC
    cmp ax, bx
    jl label_clamp_min
    cmp ax, cx
    jg label_clamp_max
    ret
label_clamp_min:
    mov ax, bx
    ret
label_clamp_max:
    mov ax, cx
    ret
p_clamp ENDP


; clamp ax to be within bx and cx, bx<=ax<=cx, if bx >= cx, ax = bx
p_clampz PROC
    cmp bx, cx
    jge label_clampz_min 
    cmp ax, bx
    jl label_clampz_min
    cmp ax, cx
    jg label_clampz_max
    ret
label_clampz_min:
    mov ax, bx
    ret
label_clampz_max:
    mov ax, cx
    dec ax
    ret
p_clampz ENDP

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
    mov [INPUT_USER+si], 0
    mov [INPUT_PWD+si], 0
    mov [DISPLAY_PWD+si], 0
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
    inc VAR_CURSOR_X 
    pop di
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


p_login_splash_input_user proc
    mov VAR_LOGIN_FOCUS, 0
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
    mov VAR_LOGIN_FOCUS, 1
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
    f_vbuffer_stack_flush_push_offset LOGIN_KEYS, 0, 24, 80d, 1d
    f_vbuffer_stack_push_offset GUI_LOGIN, GUI_LOGIN_X, GUI_LOGIN_Y, GUI_LOGIN_W, GUI_LOGIN_H
    f_color_stack_push GUI_LOGIN_X+1, GUI_LOGIN_Y+1, GUI_LOGIN_W, GUI_LOGIN_H, 00h ; shadow
    f_color_stack_push GUI_LOGIN_X,   GUI_LOGIN_Y,   GUI_LOGIN_W, GUI_LOGIN_H, 70h ; background
    f_color_stack_push GUI_LOGIN_X+2, GUI_LOGIN_Y+3, 34, 1, 1Fh ; user field 
    f_color_stack_push GUI_LOGIN_X+2, GUI_LOGIN_Y+5, 34, 1, 1Fh ; pass field
    f_color_stack_push GUI_LOGIN_X+2, GUI_LOGIN_Y+6, 34, 1, 74h ; err msg
    
    f_color_stack_push 2, 24, 3, 1, 04h  ; hotkeys 
    f_color_stack_push 16, 24, 5, 1, 04h  ; hotkeys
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
    cmp VAR_GUI_LANDING_SEL, 1
    jne label_login_splash_submit_login
    call p_signup_submit
    jmp label_login_splash_init

label_login_splash_submit_login:
    call p_login_submit
    cmp LOGIN_STATUS, 1
    je label_login_splash_key_esc
    jmp label_login_splash_init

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
    call p_handle_bsp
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

p_gui_landing_pop proc
    f_vbuffer_stack_pop
    f_vbuffer_stack_flush
    f_color_stack_popn 5
    ret
p_gui_landing_pop endp

p_gui_landing_push PROC
    f_vbuffer_stack_flush_push ASCII_ART, ASCII_ART_X, ASCII_ART_Y, ASCII_ART_W, ASCII_ART_H
    f_vbuffer_stack_flush_push GUI_LANDING_LOGIN_BTN, GUI_LANDING_X, GUI_LANDING_Y, GUI_LANDING_W, 1
    f_vbuffer_stack_flush_push GUI_LANDING_SIGNUP_BTN, GUI_LANDING_X, GUI_LANDING_Y+4, GUI_LANDING_W, 1
    f_color_stack_push 0, 0, 80, 25, 0Ah ; dark green
    f_color_stack_push 2, 24, 3, 1, 04h  ; hotkeys 
    f_color_stack_push 13, 24, 2, 1, 04h  ; hotkeys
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

; list_scroll will load from data_index to data_index+21
; p_list_scroll(int data_index);
; input: ax = data_index 
p_list_scroll PROC
    push ax
    push bx
    push cx
    push dx

    mov cx, 22
    mov bx, DATA_ITEM_ARRAY_SIZE
    cmp bx, 22
    jl label_list_scroll_below_22; copy 0-(size-1)
    mov dx, bx
    sub dx, 22
    cmp ax, dx
    jg label_list_scroll_index_out

label_list_scroll_loopstart:
    mov dx, 0 ; slot
label_list_scroll_loop:
    call p_list_write 
    inc ax
    inc dx
    loop label_list_scroll_loop
label_list_scroll_exit:
    pop dx
    pop cx
    pop bx
    pop ax
    ret

label_list_scroll_below_22:
    push si
    mov cx, 22
    lea si, GUI_ITEM_ARRAY
label_list_scroll_clear_loop:
    push si
    push offset EMPTY_GUI_ITEM
    push TYPE GUI_ITEM
    call p_strcpy
    add si, TYPE GUI_ITEM
    loop label_list_scroll_clear_loop
    pop si
    mov cx, bx
    cmp cx, 0
    je label_list_scroll_exit
    mov ax, 0
    jmp label_list_scroll_loopstart
label_list_scroll_index_out:
    mov ax, dx
    jmp label_list_scroll_loopstart
p_list_scroll ENDP

; copies data to view_list_slot
; p_list_write(int list_slot, int data_index);
; ax : data_index
; dx : slot
p_list_write PROC
    push di
    push si
    push cx
    push bx
    push ax
    push dx

    push ax
    inc ax
    lea dx, TEMP_BUFFER ; convert data_index
    call p_itoa
    mov bx, cx

    pop ax
    mov cx, TYPE DATA_ITEM ; data ptr
    mul cx
    mov di, ax

    pop ax
    push ax
    mov cx, TYPE GUI_ITEM ; gui ptr
    mul cx
    mov si, ax

    lea ax, [GUI_ITEM_ARRAY+si].m_gui_num
    push ax
    mov cx, I_NUM_SIZE
    sub cx, bx
    add ax, cx 
    push offset BLANK_32
    push I_NUM_SIZE
    call p_strcpy
    push ax
    push offset TEMP_BUFFER
    push bx
    call p_strcpy

    lea ax, [GUI_ITEM_ARRAY+si].m_gui_name
    push ax
    lea ax, [DATA_ITEM_ARRAY+di].m_dat_name
    push ax
    push I_NAME_SIZE
    call p_strcpy
    
    lea ax, [GUI_ITEM_ARRAY+si].m_gui_price
    push ax
    lea ax, [DATA_ITEM_ARRAY+di].m_dat_price
    push ax
    push I_PRICE_SIZE
    call p_strcpy
    
    lea ax, [GUI_ITEM_ARRAY+si].m_gui_categ
    push ax
    lea ax, [DATA_ITEM_ARRAY+di].m_dat_categ
    push ax
    push I_CATEG_SIZE
    call p_strcpy
    
    pop dx
    pop ax
    pop bx
    pop cx
    pop si
    pop di
    ret
p_list_write ENDP



p_gui_landing_main proc
    f_pusha
    call p_gui_landing_push
    call p_display_gui
    push 0
    push GUI_LANDING_Y
main_reset:
    pop ax
    f_set_cursor_state 2, GUI_LANDING_X, ax, 32d, 1d, GRAY_BLK
    mov VAR_KEYLISTENER_COLOR, 00h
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
    cmp LOGIN_STATUS, 1
    je main_view_list
    jmp main_reset

main_view_list:
    call p_gui_landing_pop
    call p_gui_view_list_main
    call p_gui_landing_push
    mov LOGIN_STATUS, 0
    jmp main_reset

key_escape:
    f_print MSG_EXIT
    f_popa
    ret
p_gui_landing_main endp

; ------------------

p_gui_view_list_push PROC
    f_color_stack_push 0, 24, 80, 1, 1Eh
    f_color_stack_push 0, 0, 80, 1, 70h
    f_color_stack_push 0, 24, 80, 1, 70h
    f_vbuffer_stack_flush_push GUI_VIEW_LIST, GUI_VIEW_LIST_X, GUI_VIEW_LIST_Y, GUI_VIEW_LIST_W, GUI_VIEW_LIST_H
    ret
p_gui_view_list_push endp

p_gui_view_list_pop proc
    f_vbuffer_stack_popn 1
    f_vbuffer_stack_flush
    f_color_stack_popn 3
    
    ret    
p_gui_view_list_pop endp

p_gui_view_list_selupdate proc
    mov cx, 0
    mov ax, DATA_ITEM_ARRAY_SIZE
    cmp ax, 22
    jl l_gui_view_list_selupdate_underflow
    sub ax, 22
    mov cx, ax
l_gui_view_list_selupdate_underflow:
    mov ax, VAR_DATA_LIST_INDEX
    mov bx, 0
    call p_clamp
    mov VAR_DATA_LIST_INDEX, ax
    call p_list_scroll
    ret
p_gui_view_list_selupdate endp

p_gui_view_list_update_cursor proc
    mov ax, VAR_GUI_LIST_INDEX
    add ax, 2
    mov VAR_CURSOR_Y,ax
    ret
p_gui_view_list_update_cursor endp

p_gui_view_list_update_scrolldown proc
    mov ax, VAR_GUI_LIST_INDEX
    inc ax
    cmp ax, DATA_ITEM_ARRAY_SIZE
    jge l_gui_view_list_update_scrolldown_exit ;  size <= index, bad dont update
    mov VAR_GUI_LIST_INDEX, ax
    cmp ax, 21
    jle l_gui_view_list_update_scrolldown_exit ; update gi
    mov VAR_GUI_LIST_INDEX, 21
    inc VAR_DATA_LIST_INDEX
    stc
    ret
l_gui_view_list_update_scrolldown_exit:
    clc
    ret
p_gui_view_list_update_scrolldown endp

p_gui_view_list_update_scrollup proc
    mov ax, VAR_GUI_LIST_INDEX
    cmp ax, 0
    je l_gvl_update_scrollup_zero 
    dec VAR_GUI_LIST_INDEX
    clc
    ret
l_gvl_update_scrollup_zero:
    dec VAR_DATA_LIST_INDEX
    stc
    ret
p_gui_view_list_update_scrollup endp


; convert number VAR_DATA_LIST_INDEX and display it
p_gui_view_list_update_selidx proc
    ; p_itoa(ax num, dx [ptr buffer]): cx size
    ; p_strcpyn(dest, src, size, dest_cap, CF: right_align)
    f_pusha
    
    push offset GUI_SELIDX
    push offset BLANK_32
    push 4
    push 4
    stc
    call p_strcpyn

    push offset GUI_QUANTITY
    push offset BLANK_32
    push 2
    push 2
    stc
    call p_strcpyn

    mov ax, VAR_DATA_LIST_INDEX
    add ax, VAR_GUI_LIST_INDEX
    inc ax
    lea dx, VOLATILE_BUFFER
    call p_itoa

    push offset GUI_SELIDX
    push offset VOLATILE_BUFFER
    push cx
    push 4
    stc
    call p_strcpyn

    mov ax, VAR_GUI_LIST_QTY
    lea dx, VOLATILE_BUFFER
    call p_itoa
    
    push offset GUI_QUANTITY
    push offset VOLATILE_BUFFER
    push cx
    push 2
    stc
    call p_strcpyn


    f_popa
    ret
p_gui_view_list_update_selidx endp

p_gui_cart_update proc
    f_pusha
    call p_cart_scroll

    call p_calc_cart_total

    mov ax, CART_TOTAL
    lea dx, VOLATILE_BUFFER
    call p_itoa
    
    push offset [GUI_ITEM_ARRAY+TYPE GUI_ITEM*21].m_gui_categ
    push offset VOLATILE_BUFFER
    push cx
    push I_CATEG_SIZE
    stc
    call p_strcpyn

    push offset [GUI_ITEM_ARRAY+TYPE GUI_ITEM*21].m_gui_price
    push offset CART_TOTAL_HEADER
    push 5
    push I_PRICE_SIZE
    clc
    call p_strcpyn

    f_popa
p_gui_cart_update endp


p_calc_cart_total proc
    cmp CART_SIZE, 0
    je l_calc_cart_total_zero
    xor di, di
    mov cx, CART_SIZE
    xor bx, bx
l_calc_cart_total:
    lea dx, [GUI_ITEM_ARRAY+di].m_gui_categ
    call p_atoi
    add bx, ax
    add di, TYPE GUI_ITEM
    loop l_calc_cart_total
    mov CART_TOTAL, bx
l_calc_cart_total_done:
    ret
l_calc_cart_total_zero:
    mov CART_TOTAL, 0
    ret
p_calc_cart_total endp





p_gui_cart_init proc
    push offset CART_ITEM_ARRAY+TYPE DATA_ITEM*21+I_NAME_SIZE
    push offset CART_TOTAL_HEADER
    push 5
    push 5
    call p_strcpyn
    ret
p_gui_cart_init endp

p_gui_cart_push proc
    push offset GUI_VIEW_LIST
    push offset GUI_VIEW_LIST_HEADER_CART
    push 160
    call p_strcpy
    push offset GUI_VIEW_HOTKEYS
    push offset GUI_CART_HOTKEYS
    push 80
    call p_strcpy
    ret
p_gui_cart_push endp

p_gui_cart_main_delete proc
    cmp CART_SIZE, 0
    je l_gui_cart_main_delete_exit

    mov ax, VAR_GUI_LIST_INDEX
    mov bx, 0
    mov cx, CART_SIZE
    dec cx
    call p_clampz
    shl ax, 2
    
    lea si, CART_LIST
    add si, ax
    call p_gui_cart_delete
l_gui_cart_main_delete_exit:
    ret
p_gui_cart_main_delete endp



p_gui_cart_main_qty_inc proc
    cmp CART_SIZE, 0
    je l_gui_cart_main_qty_inc_exit

    mov ax, VAR_GUI_LIST_INDEX
    mov bx, 0
    mov cx, CART_SIZE
    dec cx
    call p_clampz
    shl ax, 2
    
    lea si, CART_LIST
    add si, ax

    cmp word ptr [si+2], 99
    je l_gui_cart_main_qty_inc_exit
    inc word ptr [si+2]
l_gui_cart_main_qty_inc_exit:
    ret
p_gui_cart_main_qty_inc endp



p_gui_cart_main_qty_dec proc
    cmp CART_SIZE, 0
    je l_gui_cart_main_qty_dec_exit

    mov ax, VAR_GUI_LIST_INDEX
    mov bx, 0
    mov cx, CART_SIZE
    dec cx
    call p_clampz
    shl ax, 2
    
    lea si, CART_LIST
    add si, ax

    cmp word ptr [si+2], 1
    je l_gui_cart_main_qty_dec_exit
    dec word ptr [si+2]
l_gui_cart_main_qty_dec_exit:
    ret
p_gui_cart_main_qty_dec endp



p_gui_cart_pop proc
    push offset GUI_VIEW_LIST
    push offset GUI_VIEW_LIST_HEADER_MAIN
    push 160
    call p_strcpy
    push offset GUI_VIEW_HOTKEYS
    push offset GUI_LIST_HOTKEYS
    push 80
    call p_strcpy
    ret
p_gui_cart_pop endp

p_gui_cart_main proc
    push VAR_GUI_LIST_INDEX
    call p_gui_cart_push
    mov VAR_GUI_LIST_INDEX, 0
l_gui_cart_main_init:
    mov ax, VAR_GUI_LIST_INDEX
    add ax, 2
    mov VAR_KEYLISTENER_COLOR, 77h
    f_set_cursor_state 2, 0, ax, 80d, 1d, CYAN_W
    call p_gui_cart_init
l_gui_cart_main_selupdate:
    call p_gui_cart_update
    call p_gui_view_list_update_cursor
    call p_display_gui
l_gui_cart_main_loop:
    call p_check_keyevent
    jz l_gui_cart_main_loop

    call p_read_keyevent 
    cmp ah, 4Bh ; left
    je l_gui_cart_main_left
    cmp ah, 4Dh ; right
    je l_gui_cart_main_right
    cmp ah, 48h ; up
    je l_gui_cart_main_up
    cmp ah, 50h ; down
    je l_gui_cart_main_down
    cmp ah, 1Ch ; enter
    je l_gui_cart_main_confirm
    cmp ah, 3Ch ; f2
    je l_gui_cart_main_exit
    cmp ah, 53h ; del
    je l_gui_cart_main_delete
    jmp l_gui_cart_main_loop
l_gui_cart_main_up:
    cmp VAR_GUI_LIST_INDEX, 0
    je l_gui_cart_main_loop
    dec VAR_GUI_LIST_INDEX
    jmp l_gui_cart_main_selupdate
l_gui_cart_main_down:
    cmp VAR_GUI_LIST_INDEX, 20
    jge l_gui_cart_main_loop
    inc VAR_GUI_LIST_INDEX
    jmp l_gui_cart_main_selupdate

l_gui_cart_main_left:
    call p_gui_cart_main_qty_dec
    jmp l_gui_cart_main_selupdate
l_gui_cart_main_right:
    call p_gui_cart_main_qty_inc
    jmp l_gui_cart_main_selupdate
l_gui_cart_main_delete:
    call p_gui_cart_main_delete
    jmp l_gui_cart_main_selupdate
l_gui_cart_main_confirm:
    call p_gui_cart_main_confirm
l_gui_cart_main_exit:
    call p_gui_cart_pop
    pop VAR_GUI_LIST_INDEX
    ret
p_gui_cart_main endp



p_gui_cart_main_confirm proc
    f_vbuffer_stack_flush_push GUI_CHECKOUT, GUI_CHECKOUT_X, GUI_CHECKOUT_Y, GUI_CHECKOUT_W, GUI_CHECKOUT_H
    f_color_stack_push GUI_CHECKOUT_X, GUI_CHECKOUT_Y, GUI_CHECKOUT_W, GUI_CHECKOUT_H,  70h

    call p_display_gui
l_gui_cart_main_confirm_loop:
    call p_check_keyevent
    jz l_gui_cart_main_confirm_loop

    call p_read_keyevent 
    cmp ah, 1Ch ; enter
    je l_gui_cart_main_confirm_exit
    jmp l_gui_cart_main_confirm_loop

l_gui_cart_main_confirm_exit:
    call p_gui_cart_reset
    f_vbuffer_stack_pop
    f_color_stack_pop
    ret
p_gui_cart_main_confirm endp

p_gui_cart_reset proc
    mov cx, 21
    lea si, CART_LIST
p_gui_cart_reset_loop:
    mov word ptr [si], 100
    mov word ptr [si+2], 0
    add si, TYPE CART_ITEM
    loop p_gui_cart_reset_loop
    mov CART_SIZE, 0
    ret
p_gui_cart_reset endp


p_gui_add_to_cart proc
    f_pusha
    cmp CART_SIZE, 21
    jge l_gui_add_to_cart_end

    mov ax, CART_SIZE
    shl ax, 2
    mov si, ax

    mov ax, VAR_GUI_LIST_INDEX
    add ax, VAR_DATA_LIST_INDEX

    mov cx, CART_SIZE
    cmp cx, 0
    je l_gui_add_to_cart_proceed    
    mov di, 0
l_gui_add_to_cart_find_duplicate:
    cmp word ptr CART_LIST[di], ax
    je l_gui_add_to_cart_exists 
    add di, TYPE CART_ITEM
    loop l_gui_add_to_cart_find_duplicate
    jmp l_gui_add_to_cart_proceed;

l_gui_add_to_cart_exists:
    mov ax, VAR_GUI_LIST_QTY
    add ax, word ptr [CART_LIST+di+2]
    mov bx, 1
    mov cx, 99
    call p_clamp
    mov word ptr [CART_LIST+di+2], ax
    jmp l_gui_add_to_cart_end
    
l_gui_add_to_cart_proceed:
    mov word ptr [CART_LIST+si], ax
    mov ax, VAR_GUI_LIST_QTY
    mov word ptr [CART_LIST+si+2], ax
    inc CART_SIZE

l_gui_add_to_cart_end:
    f_popa
    ret
p_gui_add_to_cart endp



p_gui_view_list_delete proc
    f_pusha
    cmp DATA_ITEM_ARRAY_SIZE, 0
    je l_gui_view_list_delete_end

    mov ax, VAR_DATA_LIST_INDEX
    add ax, VAR_GUI_LIST_INDEX
    push ax
    mov bx, TYPE DATA_ITEM
    mul bx
    mov cx, ax ; offset
    mov ax, DATA_ITEM_ARRAY_SIZE
    mul bx
    push ax; end of array
    sub ax, cx ; bytes to move

    cmp ax, TYPE DATA_ITEM
    jl l_gui_view_list_delete_clear
l_gui_view_list_delete_shift:
    lea si, DATA_ITEM_ARRAY
    add si, cx
    push si ; offset
    add si, TYPE DATA_ITEM
    push si ; src
    push ax ; bytes
    call p_strcpy

l_gui_view_list_delete_clear:
    pop cx ; end of array bytes (not offset)
    sub cx, TYPE DATA_ITEM
    lea si, DATA_ITEM_ARRAY
    add si, cx
    
    push si
    push offset EMPTY_DATA_ITEM
    push TYPE DATA_ITEM
    call p_strcpy

l_gui_view_list_delete_dec:
    pop ax ; search and delete in our cart_list
    call p_gui_cart_find_delete

    dec DATA_ITEM_ARRAY_SIZE
    mov ax, VAR_GUI_LIST_INDEX
    cmp ax, DATA_ITEM_ARRAY_SIZE
    jl l_gui_view_list_delete_end
    cmp ax, 0
    jle l_gui_view_list_delete_end 
    dec VAR_GUI_LIST_INDEX


l_gui_view_list_delete_end:
    f_popa
    ret
    
p_gui_view_list_delete endp


; p_gui_cart_find_delete(ax: id)
p_gui_cart_find_delete proc
    push si
    push cx
    push ax
    push ax
    mov cx, CART_SIZE
    cmp cx, 0
    je l_gui_cart_find_delete_end
    lea si, CART_LIST
l_gui_cart_find_delete_loop:
    cmp word ptr [si], ax
    je l_gui_cart_delete_find_match 
    add si, TYPE CART_ITEM
    loop l_gui_cart_find_delete_loop
    jmp l_gui_cart_find_delete_end;
l_gui_cart_delete_find_match:
    call p_gui_cart_delete
l_gui_cart_find_delete_end:
    pop ax
    call p_gui_cart_fix_id
    pop ax
    pop cx
    pop si
    ret
p_gui_cart_find_delete endp
 

p_gui_cart_fix_id proc
    mov cx, CART_SIZE
    cmp cx, 0
    je l_gui_cart_fix_id_end
    lea si, CART_LIST
l_gui_cart_fix_id_loop:
    cmp word ptr [si], ax
    jle l_gui_cart_fix_id_continue 
    dec word ptr [si]
l_gui_cart_fix_id_continue:
    add si, TYPE CART_ITEM
    loop l_gui_cart_fix_id_loop
l_gui_cart_fix_id_end:
    ret
p_gui_cart_fix_id endp


; p_gui_cart_delete(si: ptr to where to delete) 
p_gui_cart_delete proc
    f_pusha
    cmp CART_SIZE, 0
    je l_gui_cart_delete_end
l_gui_cart_delete_match:
    mov ax, CART_SIZE
    shl ax, 2
    lea di, CART_LIST
    add di, ax
    sub di, si ; total shit to move
    cmp di, TYPE CART_ITEM
    jl l_gui_cart_delete_clear

l_gui_cart_delete_shift:
    push si
    add si, TYPE CART_ITEM
    push si
    push di
    call p_strcpy

l_gui_cart_delete_clear:
    dec CART_SIZE
    mov ax, CART_SIZE
    shl ax, 2
    lea bx, CART_LIST
    add ax, bx
    push ax
    push offset EMPTY_CART_ITEM
    push TYPE CART_ITEM
    call p_strcpy


l_gui_cart_delete_end:
    f_popa
    ret
p_gui_cart_delete endp




p_gui_view_list_main proc
    f_pusha
    call p_gui_view_list_push

l_gui_view_list_reset:
    mov VAR_GUI_MANAGE_MODE, 0
    mov ax, VAR_GUI_LIST_INDEX
    add ax, 2
    mov VAR_KEYLISTENER_COLOR, 77h
    f_set_cursor_state 2, 0, ax, 80d, 1d, CYAN_W
l_gui_view_list_selupdate:
    call p_gui_view_list_selupdate
l_gui_view_list_update:
    call p_gui_view_list_update_cursor
    call p_gui_view_list_update_selidx
    call p_display_gui
l_gui_view_list_loop:
    call p_check_keyevent
    jz l_gui_view_list_loop

    call p_read_keyevent 
    cmp ah, 4Bh ; left
    je l_gui_view_list_key_left
    cmp ah, 4Dh ; right
    je l_gui_view_list_key_right
    cmp ah, 48h ; up
    je l_gui_view_list_key_up
    cmp ah, 50h ; down
    je l_gui_view_list_key_down
    cmp ah, 1Ch ; enter
    je l_gui_view_list_key_enter
    cmp ah, 3Ch ; f2
    je l_gui_view_list_key_f2
    cmp ah, 3Dh ; f3
    je l_gui_view_list_key_f3
    cmp ah, 3Eh ; f3
    je l_gui_view_list_key_f4
    cmp ah, 53h 
    je l_gui_view_list_key_del
    cmp ah, 01h ; esc
    je l_gui_view_list_exit
    jmp l_gui_view_list_update

l_gui_view_list_key_left:
    mov ax, VAR_GUI_LIST_QTY
    cmp ax, 1
    je l_gui_view_list_update
    dec VAR_GUI_LIST_QTY
    jmp l_gui_view_list_selupdate
l_gui_view_list_key_right:
    mov ax, VAR_GUI_LIST_QTY
    cmp ax, 99
    jge l_gui_view_list_update
    inc VAR_GUI_LIST_QTY
    jmp l_gui_view_list_selupdate

l_gui_view_list_key_down:
    call p_gui_view_list_update_scrolldown
    jc l_gui_view_list_selupdate
    jmp l_gui_view_list_update
l_gui_view_list_key_up:
    call p_gui_view_list_update_scrollup
    jc l_gui_view_list_selupdate
    jmp l_gui_view_list_update
l_gui_view_list_key_enter:
    call p_gui_add_to_cart
    jmp l_gui_view_list_reset
l_gui_view_list_key_f2:
    call p_gui_cart_main
    jmp l_gui_view_list_reset
l_gui_view_list_key_f3: ; edit
    mov VAR_GUI_MANAGE_MODE, 1
l_gui_view_list_key_f4: ; create
    call p_gui_manage_main
    jmp l_gui_view_list_reset
l_gui_view_list_key_del:
    call p_gui_view_list_delete
    jmp l_gui_view_list_reset

l_gui_view_list_exit:
    call p_gui_view_list_pop
    f_popa
    ret
p_gui_view_list_main endp

p_load_data_strtok proc
    lea dx, TOKEN_DELIMITERS
    lea di, TOKEN_BUFFER
    call p_strtok
    ret
p_load_data_strtok endp

p_load_item_data proc
    mov al, 0h
    lea dx, VAR_SAVE_ITEM_FILENAME
    call p_fopen
    jc  l_load_item_data_exit       ; If Carry Flag is set, an error occurred
    mov VAR_FILE_HANDLE_READ, ax
    
l_load_item_data_loop:
    lea di, TEMP_BUFFER         
    mov bx, VAR_FILE_HANDLE_READ
    mov cx, 512
    call p_freadline
    cmp ax, 0
    je l_load_item_data_done

    
    mov ax, DATA_ITEM_ARRAY_SIZE
    mov bx, TYPE DATA_ITEM 
    mul bx
    lea bx, DATA_ITEM_ARRAY
    add bx, ax

    push I_CATEG_SIZE
    push I_PRICE_SIZE
    push I_NAME_SIZE
    xor di,di 
    push di
    mov bp, sp
    
    lea si, TEMP_BUFFER
    call p_load_data_strtok
    jc l_load_item_data_token_done
    inc DATA_ITEM_ARRAY_SIZE
    jmp l_load_item_data_tokenizeinit
l_load_item_data_tokenize:
    xor si,si
    call p_load_data_strtok
    jc l_load_item_data_token_done;
    mov si, [bp]
    add bx, [bp+si]
l_load_item_data_tokenizeinit:
    mov cx, ax
    mov si, [bp]
    cmp si, 4
    jg l_load_item_data_token_done
    ; do something to token
    push bx
    push offset TOKEN_BUFFER
    push cx
    push [bp+si+2]
    cmp si, 2
    clc
    jne l_load_item_data_strcpy
    stc
l_load_item_data_strcpy:
    call p_strcpyn
    
    add word ptr [bp], 2
    jmp l_load_item_data_tokenize
l_load_item_data_token_done:
    pop ax
    pop ax
    pop ax
    pop ax
    jmp l_load_item_data_loop

l_load_item_data_done:
    mov ah, 3Eh
    mov bx, VAR_FILE_HANDLE_READ
    int 21h
l_load_item_data_exit:
    ret
p_load_item_data endp

p_load_auth_data proc
    mov al, 0h
    lea dx, VAR_SAVE_AUTH_FILENAME
    call p_fopen
    jc  l_load_auth_data_exit       ; If Carry Flag is set, an error occurred
    mov VAR_FILE_HANDLE_READ, ax
    
l_load_auth_data_loop:
    lea di, TEMP_BUFFER         
    mov bx, VAR_FILE_HANDLE_READ
    mov cx, 512
    call p_freadline
    cmp ax, 0
    je l_load_auth_data_done

    mov ax, AUTH_ITEM_ARRAY_SIZE
    mov bx, TYPE AUTH_ITEM 
    mul bx
    lea bx, AUTH_ITEM_ARRAY
    add bx, ax
    
    mov cx, 0
    lea si, TEMP_BUFFER
    call p_load_data_strtok
    jc l_load_auth_data_token_done
    inc AUTH_ITEM_ARRAY_SIZE
    jmp l_load_auth_data_tokenizeinit
l_load_auth_data_tokenize:
    xor si,si
    call p_load_data_strtok
    jc l_load_auth_data_token_done;
l_load_auth_data_tokenizeinit:
    cmp cx,2
    jge l_load_auth_data_token_done

    push bx
    push offset TOKEN_BUFFER
    push ax
    push 32
    clc
    call p_strcpyn
    
    inc cx
    add bx, 32
    jmp l_load_auth_data_tokenize
l_load_auth_data_token_done:
    jmp l_load_auth_data_loop

l_load_auth_data_done:
    mov ah, 3Eh
    mov bx, VAR_FILE_HANDLE_READ
    int 21h
l_load_auth_data_exit:
    ret
p_load_auth_data endp


; ==================================================
; PROCEDURE: p_strcmpn (String Compare N bytes)
; --------------------------------------------------
; input:     SI = pointer to string 1 (null-terminated reference)
;            DI = pointer to string 2
;            CX = maximum bytes to compare (N)
; return:    ZF (Zero Flag) is set (ZF=1) if strings are equal
;            ZF is clear (ZF=0) if strings are unequal
;            AX holds the difference of the first mismatching characters (AH=0)
;            DX is preserved
; ==================================================
p_strcmpn PROC
    PUSH SI
    PUSH DI
    PUSH CX
    CLD               
    
l_strcmpn_loop:
    CMP CX, 0         
    JE l_strcmpn_match 
    MOV AL, [SI]      
    CMP AL, [DI]      
    JNE l_strcmpn_mismatch ; mismatch
    
    CMP AL, 0         
    JE l_strcmpn_match ; char match

    INC SI            
    INC DI            
    DEC CX            
    JMP l_strcmpn_loop ; continue

l_strcmpn_mismatch:; uneq
    XOR AH, AH       
    MOV AL, [SI]     
    SUB AL, [DI]     
    JMP l_strcmpn_done

l_strcmpn_match: ; eq
    CMP SI, DI
l_strcmpn_done:
    POP CX
    POP DI
    POP SI
    RET
p_strcmpn ENDP

; ==========================================================
; PROCEDURE: P_STRCMPN_CUSTOM
; Description: Compares two null-terminated strings up to N bytes.
; Inputs:      SI = Pointer to String 1
;              DI = Pointer to String 2
;              CX = Maximum bytes to compare (N)
; Returns:     CF = 1 if EQUAL (up to N bytes or null)
;              CF = 0 if UNEQUAL (mismatch found)
; ==========================================================
P_STRCMPN_CUSTOM PROC
    push si
    push di
    ; CX is an input, so we don't save/restore it here if the caller doesn't need its value.
    
cmp_loop:
    ; 1. CHECK N LIMIT (Stop Condition 1)
    cmp cx, 0           ; Check if the byte limit is reached
    je is_match         ; If CX = 0, we matched the required length

    ; 2. COMPARE CHARACTERS
    mov al, [si]
    cmp al, [di]
    jne no_match        ; If characters differ, stop immediately

    ; 3. CHECK NULL TERMINATOR (Stop Condition 2)
    cmp al, 0           ; Check if the current character is null
    je is_match         ; If null, and they matched, stop successfully

    ; 4. ADVANCE POINTERS & COUNTER
    inc si
    inc di
    dec cx              ; Decrement the byte counter
    jmp cmp_loop        ; Repeat

is_match:
    stc                 ; Set Carry Flag (CF = 1)
    jmp done

no_match:
    clc                 ; Clear Carry Flag (CF = 0)

done:
    pop di
    pop si
    ret
P_STRCMPN_CUSTOM ENDP

p_login_submit proc
    mov byte ptr [VAR_CURSOR_ENABLED], 0
    call p_auth_login
    ret
p_login_submit endp


p_auth_login proc
    f_pusha
    mov cx, AUTH_ITEM_ARRAY_SIZE
    lea si, AUTH_ITEM_ARRAY
    lea di, INPUT_USER
l_auth_login_find_user: ; first find user
    push cx
    mov cx, 32
    call P_STRCMPN_CUSTOM
    pop cx
    jc l_auth_login_match ; found a username
    add si, TYPE AUTH_ITEM
    loop l_auth_login_find_user
    jmp l_auth_login_nomatch ; no match found
l_auth_login_match: 
    add si, 32
    lea di, INPUT_PWD
    mov cx, 32
    call P_STRCMPN_CUSTOM
    jnc l_auth_login_wrongpass ; wrong password

    call p_reset_login

    push offset LOGIN_ERR
    push offset MSG_LOGIN_SUCCESS
    push 32
    call p_strcpy

    mov LOGIN_STATUS, 1
    jmp l_auth_login_exit
l_auth_login_nomatch:
    push offset LOGIN_ERR
    push offset MSG_LOGIN_FAILED
    push 32
    call p_strcpy
    mov LOGIN_STATUS, 0
    jmp l_auth_login_exit
l_auth_login_wrongpass:
    push offset LOGIN_ERR
    push offset MSG_LOGIN_WRONGPASS
    push 32
    call p_strcpy
l_auth_login_exit:
    f_popa
    ret
p_auth_login endp


p_signup_submit proc
    mov byte ptr [VAR_CURSOR_ENABLED], 0
    call p_auth_create
    ret
p_signup_submit endp

p_auth_create2 proc
    f_pusha
    push offset LOGIN_ERR
    push offset MSG_SIGNUP_SUCCESS
    push 32
    call p_strcpy

    mov cx, AUTH_ITEM_ARRAY_SIZE
    cmp cx, 10
    jge label_auth_create_exit

    mov ax, cx
    mov bx, TYPE AUTH_ITEM
    mul bx

    lea si, AUTH_ITEM_ARRAY
    add si, ax

    push si 
    push offset INPUT_USER
    push INPUT_USER_SIZE
    push 32 
    clc
    call p_strcpyn

    add si, 32
    push si 
    push offset INPUT_PWD
    push INPUT_PWD_SIZE
    push 32 
    clc
    call p_strcpyn

    inc AUTH_ITEM_ARRAY_SIZE

label_auth_create_exit:
    f_popa
    ret
p_auth_create2 endp

p_auth_create proc
    f_pusha
    mov cx, AUTH_ITEM_ARRAY_SIZE
    cmp cx, 10
    jge l_auth_create_full
    lea si, AUTH_ITEM_ARRAY
    lea di, INPUT_USER
    
l_auth_create_find_user: ; find existing user
    push cx
    mov cx, 32
    call P_STRCMPN_CUSTOM
    pop cx
    jc l_auth_create_already_exist ; found a user so we exit
    add si, TYPE AUTH_ITEM
    loop l_auth_create_find_user

l_auth_create_nomatch: ; we create
    push si 
    push offset INPUT_USER
    push INPUT_USER_SIZE
    push 32 
    clc
    call p_strcpyn
    add si, 32
    push si 
    push offset INPUT_PWD
    push INPUT_PWD_SIZE
    push 32 
    clc
    call p_strcpyn
    inc AUTH_ITEM_ARRAY_SIZE


    call p_reset_login

    push offset LOGIN_ERR
    push offset MSG_SIGNUP_SUCCESS
    push 32
    call p_strcpy

    jmp l_auth_create_exit

l_auth_create_already_exist:
    push offset LOGIN_ERR
    push offset MSG_SIGNUP_FAILED
    push 32
    call p_strcpy
    jmp l_auth_create_exit

l_auth_create_full:
    push offset LOGIN_ERR
    push offset MSG_SIGNUP_FULL
    push 32
    call p_strcpy
l_auth_create_exit:
    f_popa
    ret
p_auth_create endp





; p_handle_ascii(si buffer, cx max_size, dx [ptr size]), inc VAR_CURSOR_X

p_handle_ascii proc
    cmp VAR_NUMBERS_ONLY, 0
    je l_handle_ascii_continue
    cmp al, '0'
    jl l_handle_ascii_end
    cmp al, '9'
    jg l_handle_ascii_end
l_handle_ascii_continue:
    push ax
    push di
    mov di, dx
    mov ax, [di]
    cmp ax, cx
    jge l_handle_ascii_end_pop
    
    inc ax
    mov [di], ax
    inc VAR_CURSOR_X 
    pop di
    pop ax

    mov [si], al
    inc si
    ret
l_handle_ascii_end_pop:
    pop di
    pop ax
l_handle_ascii_end:
    ret
p_handle_ascii endp

; PLS SET VAR_LOGIN_FOCUS TO 0 
; p_handle_ascii(si buffer, dx [ptr size]), dec VAR_CURSOR_X
p_handle_bsp proc 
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
    mov byte ptr [si], 0

    mov al, VAR_LOGIN_FOCUS
    cmp al, 0
    je label_bsp_proc_end
    dec di
    mov byte ptr [di], 0
    jmp label_bsp_proc_end    
label_bsp_proc_end_pop:
    pop di
label_bsp_proc_end:
    ret
p_handle_bsp endp


p_gui_manage_pop proc
    push offset GUI_VIEW_HOTKEYS
    push offset GUI_LIST_HOTKEYS
    push 80
    call p_strcpy
    f_vbuffer_stack_popn 2
    f_vbuffer_stack_flush
    f_color_stack_popn 6
    ret
p_gui_manage_pop endp


p_gui_manage_push PROC
    cmp VAR_GUI_MANAGE_MODE, 1
    je l_gui_manage_push_edit_mode
l_gui_manage_push_create_mode:
    push offset GUI_MANAGE_HEADER
    push offset GUI_MANAGE_HEADER_CREATE
    push 44
    call p_strcpy
    jmp l_gui_manage_push_main
l_gui_manage_push_edit_mode:
    push offset GUI_MANAGE_HEADER
    push offset GUI_MANAGE_HEADER_EDIT
    push 44
    call p_strcpy
l_gui_manage_push_main:

    f_vbuffer_stack_flush_push GUI_EDIT_HOTKEYS, 0, 24, 80, 1
    f_vbuffer_stack_flush_push GUI_MANAGE, GUI_MANAGE_X, GUI_MANAGE_Y, GUI_MANAGE_W, GUI_MANAGE_H
    f_color_stack_push GUI_MANAGE_X, GUI_MANAGE_Y, GUI_MANAGE_W, GUI_MANAGE_H, 70h
    ; field name
    f_color_stack_push GUI_MANAGE_X+2, GUI_MANAGE_Y+3, I_NAME_SIZE+2, 1, 1Fh
    ; field price
    f_color_stack_push GUI_MANAGE_X+2, GUI_MANAGE_Y+5, I_CATEG_SIZE+2, 1, 1Fh
    ; field categ
    f_color_stack_push GUI_MANAGE_X+2, GUI_MANAGE_Y+7, I_CATEG_SIZE+2, 1, 1Fh
    f_color_stack_push GUI_MANAGE_X+GUI_MANAGE_W-21, GUI_MANAGE_Y+9, 9, 1, 20h
    f_color_stack_push GUI_MANAGE_X+GUI_MANAGE_W-10, GUI_MANAGE_Y+9, 8, 1, 40h
    ret
p_gui_manage_push endp

p_gui_manage_input_name proc
    mov VAR_LOGIN_FOCUS, 0
    mov VAR_GUI_MANAGE_FOCUS, 0
    mov ax, INPUT_NAME_SIZE
    mov dx, ax
    add ax, GUI_MANAGE_X+3
    f_set_cursor_pos 1, ax, GUI_MANAGE_Y+3
    lea ax, INPUT_NAME
    add ax, dx  
    mov si, ax
    lea dx, INPUT_NAME_SIZE
    mov cx, I_NAME_SIZE
    ret
p_gui_manage_input_name endp


p_gui_manage_input_price proc
    mov VAR_LOGIN_FOCUS, 0
    mov VAR_GUI_MANAGE_FOCUS, 1
    mov ax, INPUT_PRICE_SIZE
    mov dx, ax
    add ax, GUI_MANAGE_X+3
    f_set_cursor_pos 1, ax, GUI_MANAGE_Y+5
    lea ax, INPUT_PRICE
    add ax, dx  
    mov si, ax
    lea dx, INPUT_PRICE_SIZE
    mov cx, I_PRICE_SIZE
    ret
p_gui_manage_input_price endp


p_gui_manage_input_categ proc
    mov VAR_LOGIN_FOCUS, 0
    mov VAR_GUI_MANAGE_FOCUS, 2
    mov ax, INPUT_CATEG_SIZE
    mov dx, ax
    add ax, GUI_MANAGE_X+3
    f_set_cursor_pos 1, ax, GUI_MANAGE_Y+7
    lea ax, INPUT_CATEG
    add ax, dx  
    mov si, ax
    lea dx, INPUT_CATEG_SIZE
    mov cx, I_CATEG_SIZE
    ret
p_gui_manage_input_categ endp

p_gui_manage_input_confirm proc
    mov VAR_LOGIN_FOCUS, 0
    mov VAR_GUI_MANAGE_FOCUS, 3
    f_set_cursor_state 2, GUI_MANAGE_X+GUI_MANAGE_W-21, GUI_MANAGE_Y+9, 9, 1, 3Eh
    ret
p_gui_manage_input_confirm endp

p_gui_manage_input_cancel proc
    mov VAR_LOGIN_FOCUS, 0
    mov VAR_GUI_MANAGE_FOCUS, 4
    f_set_cursor_state 2, GUI_MANAGE_X+GUI_MANAGE_W-10, GUI_MANAGE_Y+9, 8, 1, 3Eh
    ret
p_gui_manage_input_cancel endp


;CART_ITEM_ARRAY_SIZE
p_cart_scroll PROC
    push ax
    push bx
    push cx
    push dx
    mov cx, 22
l_cart_scroll_loopstart:
    mov ax, 0 ; data idx
    mov dx, 0 ; gui slot
l_cart_scroll_loop:
    call p_cart_write 
    inc ax
    inc dx
    loop l_cart_scroll_loop
l_cart_scroll_exit:
    pop dx
    pop cx
    pop bx
    pop ax
    ret
p_cart_scroll ENDP

; copies data to view_list_slot
; p_cart_write(int list_slot, int data_index);
; same as to p_list_write
; ax : data_index
; dx : slot
p_cart_write PROC
    f_pusha
    mov bp, sp

    mov ax, [bp+12] ; access cart_item
    shl ax, 2
    mov di, ax
    mov ax, word ptr [CART_LIST+di+2] ; quantity
    push ax
    mov ax, word ptr [CART_LIST+di]   ; id
    push ax
    cmp ax, 100
    jl l_cart_write_normal
    mov ax, 100
l_cart_write_normal:
    mov cx, TYPE DATA_ITEM ; data ptr
    mul cx
    mov di, ax

    mov ax, [bp+6] ; access gui slot
    mov cx, TYPE GUI_ITEM ; gui ptr
    mul cx
    mov si, ax

; CLEAR
    lea ax, [GUI_ITEM_ARRAY+si].m_gui_num
    push ax
    push offset ZERO_64
    push I_NUM_SIZE
    call p_strcpy

    lea ax, [GUI_ITEM_ARRAY+si].m_gui_name
    push ax
    push offset ZERO_64
    push I_NAME_SIZE
    call p_strcpy

    lea ax, [GUI_ITEM_ARRAY+si].m_gui_price
    push ax
    push offset ZERO_64
    push I_PRICE_SIZE
    call p_strcpy

    lea ax, [GUI_ITEM_ARRAY+si].m_gui_categ
    push ax
    push offset BLANK_64
    push I_CATEG_SIZE
    call p_strcpy

    pop ax ; pop id
    cmp ax, 100
    jl  l_cart_write_continue
    pop ax
    f_popa
    ret

l_cart_write_continue:
    mov ax, [bp+12]
    inc ax
    lea dx, VOLATILE_BUFFER
    call p_itoa

    lea ax, [GUI_ITEM_ARRAY+si].m_gui_num
    push ax
    push offset VOLATILE_BUFFER
    push cx
    push I_NUM_SIZE
    stc
    call p_strcpyn


    lea ax, [GUI_ITEM_ARRAY+si].m_gui_name
    push ax
    lea ax, [DATA_ITEM_ARRAY+di].m_dat_name
    push ax
    push I_NAME_SIZE
    call p_strcpy

    pop ax ; quantity
    push ax
    lea dx, VOLATILE_BUFFER
    call p_itoa

    lea ax, [GUI_ITEM_ARRAY+si].m_gui_price
    push ax
    push offset VOLATILE_BUFFER
    push cx
    push I_PRICE_SIZE
    stc
    call p_strcpyn
    
    lea dx, [DATA_ITEM_ARRAY+di].m_dat_price
    call p_atoi

    pop bx ; quantity
    mul bx
    
    lea dx, VOLATILE_BUFFER
    call p_itoa

    lea ax, [GUI_ITEM_ARRAY+si].m_gui_categ
    push ax
    push offset VOLATILE_BUFFER
    push cx
    push I_CATEG_SIZE
    stc
    call p_strcpyn

    f_popa
    ret
p_cart_write ENDP



p_gui_manage_new_item proc
    mov ax, DATA_ITEM_ARRAY_SIZE
    cmp ax, 100
    je l_gui_manage_new_item_exit
    mov bx, TYPE DATA_ITEM
    mul bx
    lea di, DATA_ITEM_ARRAY
    add di, ax

    push di
    push offset INPUT_NAME
    push INPUT_NAME_SIZE
    push I_NAME_SIZE
    clc
    call p_strcpyn
    add di, I_NAME_SIZE
    
    push di
    push offset INPUT_PRICE
    push INPUT_PRICE_SIZE
    push I_PRICE_SIZE
    stc
    call p_strcpyn

    add di, I_PRICE_SIZE
    push di
    push offset INPUT_CATEG
    push INPUT_CATEG_SIZE
    push I_CATEG_SIZE
    clc
    call p_strcpyn

    inc DATA_ITEM_ARRAY_SIZE
    

l_gui_manage_new_item_exit:
    ret
p_gui_manage_new_item endp

; p_gui_manage_edit_item(ax : slot)
p_gui_manage_edit_item proc
    
    cmp ax, DATA_ITEM_ARRAY_SIZE
    jge l_gui_manage_edit_item_exit
    mov bx, TYPE DATA_ITEM
    mul bx
    lea di, DATA_ITEM_ARRAY
    add di, ax

    push di
    push offset ZERO_64
    push I_NAME_SIZE
    call p_strcpy
    
    push di
    push offset INPUT_NAME
    push INPUT_NAME_SIZE
    push I_NAME_SIZE
    clc
    call p_strcpyn
    
    add di, I_NAME_SIZE

    push di
    push offset ZERO_64
    push I_PRICE_SIZE
    call p_strcpy

    push di
    push offset INPUT_PRICE
    push INPUT_PRICE_SIZE
    push I_PRICE_SIZE
    stc
    call p_strcpyn

    add di, I_PRICE_SIZE

    push di
    push offset ZERO_64
    push I_CATEG_SIZE  
    call p_strcpy
    
    push di
    push offset INPUT_CATEG
    push INPUT_CATEG_SIZE
    push I_CATEG_SIZE
    clc
    call p_strcpyn

l_gui_manage_edit_item_exit:
    ret
p_gui_manage_edit_item endp

; ---
p_gui_manage_main_submit proc
    mov ax, VAR_GUI_LIST_INDEX
    add ax, VAR_DATA_LIST_INDEX
    cmp VAR_GUI_MANAGE_MODE, 1
    je l_gui_manage_edit 
l_gui_manage_create:
    call p_gui_manage_new_item
    ret
l_gui_manage_edit:
    call p_gui_manage_edit_item
    ret
p_gui_manage_main_submit endp


p_gui_manage_reset proc
    
    push offset INPUT_NAME
    push offset ZERO_64
    push I_NAME_SIZE
    call p_strcpy

    push offset INPUT_PRICE
    push offset ZERO_64
    push I_PRICE_SIZE
    call p_strcpy

    push offset INPUT_CATEG
    push offset ZERO_64
    push I_CATEG_SIZE
    call p_strcpy
    
    ret
p_gui_manage_reset endp

p_gui_manage_init proc
    cmp VAR_GUI_MANAGE_MODE, 1
    jne l_gui_manage_init_exit
    mov ax, VAR_GUI_LIST_INDEX
    add ax, VAR_DATA_LIST_INDEX
    mov bx, TYPE DATA_ITEM
    mul bx
    lea di, DATA_ITEM_ARRAY 
    add di, ax
    
    push offset INPUT_NAME
    push di
    push I_NAME_SIZE
    call p_strcpy_trim
    mov INPUT_NAME_SIZE, cx

    add di, I_NAME_SIZE
    
    push offset INPUT_PRICE
    push di
    push I_PRICE_SIZE
    call p_strcpy_trim
    mov INPUT_PRICE_SIZE, cx

    add di, I_PRICE_SIZE

    push offset INPUT_CATEG
    push di
    push I_CATEG_SIZE
    call p_strcpy_trim
    mov INPUT_CATEG_SIZE, cx

l_gui_manage_init_exit: 
    ret
p_gui_manage_init endp


p_gui_manage_main proc
    call p_gui_manage_push
    mov word ptr [VAR_CURSOR_COLOR], 9F5fh

l_gui_manage_main_init:
    mov VAR_GUI_MANAGE_FOCUS, 0
    mov VAR_LOGIN_FOCUS, 0

l_gui_manage_main_reset:
    call p_gui_manage_reset
    call p_gui_manage_init
l_gui_manage_main_focus:
    mov VAR_NUMBERS_ONLY, 0
    mov word ptr [VAR_CURSOR_COLOR], 9F5fh
    cmp VAR_GUI_MANAGE_FOCUS, 1
    je l_gui_manage_main_focus_price 
    cmp VAR_GUI_MANAGE_FOCUS, 2
    je l_gui_manage_main_focus_categ
    cmp VAR_GUI_MANAGE_FOCUS, 3
    je l_gui_manage_main_focus_confirm
    cmp VAR_GUI_MANAGE_FOCUS, 4
    je l_gui_manage_main_focus_cancel
l_gui_manage_main_focus_name:
    call p_gui_manage_input_name
    jmp l_gui_manage_main_update

l_gui_manage_main_focus_price:
    mov VAR_NUMBERS_ONLY, 1
    call p_gui_manage_input_price
    jmp l_gui_manage_main_update

l_gui_manage_main_focus_categ:
    call p_gui_manage_input_categ
    jmp l_gui_manage_main_update

l_gui_manage_main_focus_confirm:
    call p_gui_manage_input_confirm
    jmp l_gui_manage_main_update

l_gui_manage_main_focus_cancel:
    call p_gui_manage_input_cancel

l_gui_manage_main_update:
    call p_display_gui

l_gui_manage_main_loop:
    call p_check_keyevent
    jz l_gui_manage_main_loop
    
    call p_read_keyevent 
    cmp ah, 01h ; esc
    je l_gui_manage_main_end
    cmp ah, 1Ch ; enter
    je l_gui_manage_main_enter
    cmp ah, 0Eh ; backspace
    je l_gui_manage_main_bsp
    cmp ah, 48h ; up
    je l_gui_manage_main_up
    cmp ah, 50h ; down
    je l_gui_manage_main_down
    cmp al, 20h
    jl l_gui_manage_main_loop    
    cmp al, 7Eh
    jg l_gui_manage_main_loop
    cmp VAR_GUI_MANAGE_FOCUS, 2
    jg l_gui_manage_main_loop

l_gui_manage_main_ascii:
    call p_handle_ascii ; si, dx, cx
    jmp l_gui_manage_main_update
l_gui_manage_main_bsp:
    call p_handle_bsp   ; si, dx, VAR_FOCUS_0
    jmp l_gui_manage_main_update

l_gui_manage_main_up:
    dec VAR_GUI_MANAGE_FOCUS
    jmp l_gui_manage_main_focus

l_gui_manage_main_down:
    inc VAR_GUI_MANAGE_FOCUS
    jmp l_gui_manage_main_focus

l_gui_manage_main_enter:
    mov al, VAR_GUI_MANAGE_FOCUS
    cmp al, 3
    je l_gui_manage_main_submit
    cmp al, 4
    jge l_gui_manage_main_end
    inc al
    mov VAR_GUI_MANAGE_FOCUS, al
    jmp l_gui_manage_main_focus

l_gui_manage_main_submit:
    call p_gui_manage_main_submit
    ; copy to buffer
    ; TODO@GLENSH
    ; VAR_GUI_MANAGE_SEL  ; item selected
    ; VAR_GUI_MANAGE_MODE ; edit/create (create adds last)

l_gui_manage_main_end:
    mov byte ptr [VAR_CURSOR_ENABLED], 0
    call p_gui_manage_pop
    ret
p_gui_manage_main endp


; add an item to the last
p_add_item proc
    ret
p_add_item endp

; remove an item and shift the array and fill the last with spaces
p_remove_item proc
    ret
p_remove_item endp

; store in a buffer then when ok strcpy that shit
p_edit_item proc
    ret
p_edit_item endp


main:
    mov ax, @data
    mov ds, ax

    call p_load_item_data
    call p_load_auth_data

    call p_gui_landing_main
    int 27h

end main