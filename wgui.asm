.MODEL SMALL
.STACK 100H

.DATA
    ; ================= DATA SECTION =================
    
    ; --- Constants ---
    MAX_USERS       EQU 10
    MAX_MENU        EQU 9
    
    ; --- Color Attributes (Background + Foreground) ---
    ; Format: High Nibble (Back) | Low Nibble (Fore)
    COL_SPLASH      EQU 3Fh ; Cyan Back, White Text
    COL_LOGIN       EQU 1Fh ; Blue Back, White Text
    COL_MENU_BG     EQU 07h ; Black Back, Gray Text
    COL_MENU_HEAD   EQU 4Eh ; Red Back, Yellow Text
    COL_CART_HEAD   EQU 5Fh ; Purple Back, White Text
    COL_SUCCESS     EQU 2Fh ; Green Back, White Text
    COL_ERROR       EQU 4Fh ; Red Back, White Text

    ; --- Global Variables ---
    current_menu_count DW 4
    cart_count      DW 0
    
    ; --- ASCII ART ---
    logo_1          DB ' ______   _____   _____   _____  ', 0Dh, 0Ah
                    DB '|   ___| |     | |     | |     | ', 0Dh, 0Ah
                    DB '|   ___| |  |  | |  |  | |  |  | ', 0Dh, 0Ah
                    DB '|___|    |_____| |_____| |_____| ', 0Dh, 0Ah, 0Dh, 0Ah
                    DB '      ORDERING   SYSTEM v2.0     ', 0Dh, 0Ah, '$'

    welcome_msg     DB 0Dh, 0Ah, '       [ PRESS ANY KEY ]$', 0Dh, 0Ah, '$'

    ; --- Menu Storage ---
    menu_names      DB 'Burger         $' 
                    DB 'Cheese Fries   $'
                    DB 'Chicken Wings  $'
                    DB 'Cold Soda      $'
                    DB 5 DUP('EMPTY          $') 
    
    menu_prices     DW 150, 85, 200, 40, 5 DUP(0)

    ; --- Cart Storage ---
    cart_indices    DB 9 DUP(0)
    cart_qtys       DW 9 DUP(0)

    ; --- Auth Storage ---
    user_count      DW 0
    users_list      DB 340 DUP(0)
    pass_list       DB 340 DUP(0)
    
    ; --- Input Buffers ---
    in_user_buf     DB 33, 0, 33 DUP(0)
    in_pass_buf     DB 33, 0, 33 DUP(0)
    in_num_buf      DB 6, 0, 6 DUP(0)
    in_text_buf     DB 16, 0, 16 DUP(0)

    ; --- Strings ---
    str_header      DB ' === FOOD MENU ===', '$'
    str_login_menu  DB 0Dh, 0Ah, 0Dh, 0Ah, '  1. Register User', 0Dh, 0Ah
                    DB '  2. Login User', 0Dh, 0Ah
                    DB '  3. Exit System', 0Dh, 0Ah, 0Dh, 0Ah
                    DB '  SELECT OPTION: $'
    
    str_menu_head   DB 0Dh, 0Ah, ' ID | ITEM NAME       | PRICE', 0Dh, 0Ah
                    DB ' ---+-----------------+------', 0Dh, 0Ah, '$'
                    
    str_menu_opt    DB 0Dh, 0Ah, 0Dh, 0Ah, ' [ACTIONS]', 0Dh, 0Ah
                    DB ' 1. Add to Cart', 0Dh, 0Ah
                    DB ' 2. View Cart / Checkout', 0Dh, 0Ah
                    DB ' 3. Admin Panel', 0Dh, 0Ah
                    DB ' 4. Logout', 0Dh, 0Ah
                    DB ' Choice: $'

    str_cart_head   DB ' === CHECKOUT CART ===', 0Dh, 0Ah, '$'
    str_cart_cols   DB 0Dh, 0Ah, ' ITEM NAME       | QTY | SUB', 0Dh, 0Ah, '$'
    str_total_msg   DB ' ---------------------------', 0Dh, 0Ah, ' GRAND TOTAL: $'
    str_cart_opt    DB 0Dh, 0Ah, 0Dh, 0Ah, ' 1. Clear  2. Pay  3. Back > $'

    str_admin_head  DB ' === ADMIN PANEL ===', 0Dh, 0Ah, '$'
    str_admin_opt   DB 0Dh, 0Ah, ' 1. Add Item  2. Del Last  3. Back > $'

    ; Prompts
    msg_enter_id    DB 0Dh, 0Ah, ' Enter Item ID: $'
    msg_enter_qty   DB 0Dh, 0Ah, ' Enter Quantity: $'
    msg_enter_name  DB 0Dh, 0Ah, ' Item Name (max 15): $'
    msg_enter_price DB 0Dh, 0Ah, ' Item Price: $'
    msg_added       DB ' >> Item Added.', 0Dh, 0Ah, '$'
    msg_full        DB ' >> Error: Limit Reached!', 0Dh, 0Ah, '$'
    msg_invalid     DB ' >> Invalid Input!', 0Dh, 0Ah, '$'
    msg_cleared     DB ' >> Cart Cleared.', 0Dh, 0Ah, '$'
    
    ; Auth prompts
    msg_reg_user    DB 0Dh, 0Ah, ' New Username: $'
    msg_reg_pass    DB 0Dh, 0Ah, ' New Password: $'
    msg_log_user    DB 0Dh, 0Ah, ' Username: $'
    msg_log_pass    DB 0Dh, 0Ah, ' Password: $'
    msg_fail        DB 0Dh, 0Ah, ' >> Login Failed.', 0Dh, 0Ah, '$'
    msg_success     DB 0Dh, 0Ah, ' >> PAYMENT SUCCESSFUL! <<', 0Dh, 0Ah, '$'
    msg_reg_ok      DB 0Dh, 0Ah, ' >> Registered Successfully.', 0Dh, 0Ah, '$'

    newline         DB 0Dh, 0Ah, '$'
    sep_bar         DB '  | $'

.CODE
MAIN PROC
    MOV AX, @DATA
    MOV DS, AX
    MOV ES, AX

    ; 1. Show Splash Screen
    CALL SPLASH_SCREEN

APP_START:
    ; 2. Login Loop
    CALL LOGIN_SYSTEM
    
    ; 3. Main Menu Loop (Only reaches here after success login)
    CALL FOOD_MENU
    
    JMP APP_START   
MAIN ENDP

; ================= VISUALS =================
SPLASH_SCREEN PROC
    ; Set Cyan Background
    MOV BH, COL_SPLASH
    CALL CLEAR_SCREEN_VAR
    
    ; Move Cursor for Logo
    MOV AH, 02h
    MOV BH, 0
    MOV DX, 0514h ; Row 5, Col 20
    INT 10h

    LEA DX, logo_1
    MOV AH, 09h
    INT 21h
    
    LEA DX, welcome_msg
    MOV AH, 09h
    INT 21h
    
    CALL WAIT_KEY
    RET
SPLASH_SCREEN ENDP

; ================= MENU LOGIC =================
FOOD_MENU PROC
MENU_LOOP:
    ; Visuals: Black BG, Red Header
    MOV BH, COL_MENU_BG
    CALL CLEAR_SCREEN_VAR
    
    ; Paint Top Bar Red
    MOV BH, COL_MENU_HEAD
    MOV CX, 0000h   ; Start 0,0
    MOV DX, 004Fh   ; End 0,79
    CALL PAINT_AREA

    ; Print Header Text
    MOV AH, 02h
    MOV DX, 0000h
    INT 10h
    LEA DX, str_header
    MOV AH, 09h
    INT 21h
    
    ; Reset Cursor
    MOV AH, 02h
    MOV DX, 0200h
    INT 10h

    LEA DX, str_menu_head
    MOV AH, 09h
    INT 21h

    ; --- Loop to print Menu Items ---
    MOV CX, current_menu_count
    CMP CX, 0
    JE SHOW_OPTS
    
    MOV BX, 0   ; Index 0

PRINT_MENU_ROW:
    PUSH CX
    PUSH BX
    
    ; Print ID (Index + 1)
    LEA DX, newline ; Indent
    MOV AH, 09h
    INT 21h
    
    MOV DL, ' '
    MOV AH, 02h
    INT 21h

    MOV AX, BX
    INC AX
    CALL PRINT_NUM
    
    LEA DX, sep_bar
    MOV AH, 09h
    INT 21h

    ; Print Name
    MOV AX, BX
    MOV CX, 16
    MUL CX
    LEA DX, menu_names
    ADD DX, AX
    MOV AH, 09h
    INT 21h
    
    LEA DX, sep_bar
    MOV AH, 09h
    INT 21h

    ; Print Price
    MOV SI, BX
    SHL SI, 1       ; Multiply by 2 for word offset
    MOV AX, menu_prices[SI]
    CALL PRINT_NUM
    
    POP BX
    POP CX
    INC BX
    LOOP PRINT_MENU_ROW

SHOW_OPTS:
    LEA DX, str_menu_opt
    MOV AH, 09h
    INT 21h
    
    MOV AH, 01h
    INT 21h
    
    CMP AL, '1'
    JE GO_ADD_CART
    CMP AL, '2'
    JE GO_VIEW_CART
    CMP AL, '3'
    JE GO_ADMIN
    CMP AL, '4'
    JE EXIT_MENU
    JMP MENU_LOOP

GO_ADD_CART:
    CALL ADD_TO_CART
    JMP MENU_LOOP
GO_VIEW_CART:
    CALL SHOW_CART
    JMP MENU_LOOP
GO_ADMIN:
    CALL ADMIN_MENU
    JMP MENU_LOOP
EXIT_MENU:
    RET
FOOD_MENU ENDP

; ================= CART LOGIC =================
ADD_TO_CART PROC
    MOV AX, cart_count
    CMP AX, MAX_MENU
    JGE AC_FULL

    LEA DX, msg_enter_id
    MOV AH, 09h
    INT 21h
    CALL GET_NUMBER ; Returns AX
    
    ; Validate ID
    DEC AX              ; Convert 1-based to 0-based
    CMP AX, 0
    JL AC_INVALID
    CMP AX, current_menu_count
    JGE AC_INVALID
    
    PUSH AX             ; Save Item Index
    
    LEA DX, msg_enter_qty
    MOV AH, 09h
    INT 21h
    CALL GET_NUMBER
    
    CMP AX, 1
    JL AC_INVALID_POP   
    
    MOV CX, AX          ; Save Qty in CX
    POP AX              ; Restore Item Index
    
    ; Store in Cart
    MOV BX, cart_count
    LEA SI, cart_indices
    MOV [SI+BX], AL     
    
    MOV DI, BX
    SHL DI, 1           
    MOV cart_qtys[DI], CX
    
    INC cart_count
    LEA DX, msg_added
    MOV AH, 09h
    INT 21h
    CALL WAIT_KEY
    RET

AC_INVALID_POP:
    POP AX
AC_INVALID:
    LEA DX, msg_invalid
    MOV AH, 09h
    INT 21h
    CALL WAIT_KEY
    RET
AC_FULL:
    LEA DX, msg_full
    MOV AH, 09h
    INT 21h
    CALL WAIT_KEY
    RET
ADD_TO_CART ENDP

SHOW_CART PROC
CART_LOOP:
    ; Visuals: Black BG, Purple Header
    MOV BH, COL_MENU_BG
    CALL CLEAR_SCREEN_VAR

    ; Paint Header Purple
    MOV BH, COL_CART_HEAD
    MOV CX, 0000h
    MOV DX, 004Fh
    CALL PAINT_AREA
    
    MOV AH, 02h
    MOV DX, 0000h
    INT 10h
    LEA DX, str_cart_head
    MOV AH, 09h
    INT 21h
    
    LEA DX, str_cart_cols
    MOV AH, 09h
    INT 21h
    LEA DX, str_total_msg ; separator
    MOV AH, 09h
    INT 21h

    MOV CX, cart_count
    CMP CX, 0
    JE CART_EMPTY

    MOV BX, 0       ; Cart Index
    XOR DI, DI      ; Grand Total Accumulator

PRINT_CART_ROW:
    PUSH CX
    PUSH BX
    
    LEA DX, newline
    MOV AH, 09h
    INT 21h
    
    MOV DL, ' '
    MOV AH, 02h
    INT 21h

    ; Get Menu Item Index
    LEA SI, cart_indices
    MOV AL, [SI+BX]
    XOR AH, AH      
    MOV SI, AX      ; SI = Menu Index

    ; Print Name
    MOV AX, SI
    MOV CX, 16
    MUL CX
    LEA DX, menu_names
    ADD DX, AX
    MOV AH, 09h
    INT 21h

    LEA DX, sep_bar
    MOV AH, 09h
    INT 21h
    
    ; Print Qty
    POP BX          ; Restore Cart Index
    PUSH BX         ; Save Cart Index
    SHL BX, 1       ; Word Offset
    MOV AX, cart_qtys[BX]
    CALL PRINT_NUM

    ; Calculate Subtotal
    PUSH BX         
    SHL SI, 1       
    MOV AX, menu_prices[SI] ; Price
    
    MOV CX, cart_qtys[BX]   
    MUL CX                  ; AX = Price * Qty
    
    ADD DI, AX              ; Add to Grand Total
    
    PUSH AX         
    LEA DX, sep_bar
    MOV AH, 09h
    INT 21h
    POP AX          
    
    CALL PRINT_NUM

    POP BX          
    POP BX          
    POP CX
    INC BX
    DEC CX
    JNZ PRINT_CART_ROW_JUMP
    JMP CART_TOTAL

PRINT_CART_ROW_JUMP:
    JMP PRINT_CART_ROW

CART_TOTAL:
    LEA DX, newline
    MOV AH, 09h
    INT 21h
    LEA DX, str_total_msg
    MOV AH, 09h
    INT 21h
    
    MOV AX, DI
    CALL PRINT_NUM
    JMP CART_OPTS

CART_EMPTY:
    LEA DX, newline
    MOV AH, 09h
    INT 21h
    LEA DX, msg_full ; "Empty"
    MOV AH, 09h
    INT 21h

CART_OPTS:
    LEA DX, str_cart_opt
    MOV AH, 09h
    INT 21h
    
    MOV AH, 01h
    INT 21h
    
    CMP AL, '3'
    JE CART_RET
    CMP AL, '1'
    JE CART_CLR
    CMP AL, '2'
    JE CART_PAY
    JMP CART_LOOP

CART_CLR:
    MOV cart_count, 0
    LEA DX, msg_cleared
    MOV AH, 09h
    INT 21h
    CALL WAIT_KEY
    JMP CART_LOOP

CART_PAY:
    ; Visual Success Screen
    MOV BH, COL_SUCCESS
    CALL CLEAR_SCREEN_VAR
    
    MOV AH, 02h
    MOV DX, 050Ah
    INT 10h

    LEA DX, msg_success
    MOV AH, 09h
    INT 21h
    CALL WAIT_KEY
    MOV cart_count, 0 
    RET               

CART_RET:
    RET
SHOW_CART ENDP

; ================= ADMIN MENU =================
ADMIN_MENU PROC
ADMIN_LOOP:
    MOV BH, COL_MENU_BG
    CALL CLEAR_SCREEN_VAR
    
    ; Paint Header
    MOV BH, 70h ; White BG, Black Text for Admin
    MOV CX, 0000h
    MOV DX, 004Fh
    CALL PAINT_AREA
    
    MOV AH, 02h
    MOV DX, 0000h
    INT 10h

    LEA DX, str_admin_head
    MOV AH, 09h
    INT 21h
    
    LEA DX, str_admin_opt
    MOV AH, 09h
    INT 21h
    
    MOV AH, 01h
    INT 21h
    
    CMP AL, '1'
    JE AD_ADD
    CMP AL, '2'
    JE AD_DEL
    CMP AL, '3'
    JE AD_RET2
    JMP ADMIN_LOOP
AD_RET2:
    ret
AD_ADD:
    MOV AX, current_menu_count
    CMP AX, MAX_MENU
    JGE AD_FULL
    
    LEA DX, msg_enter_name
    MOV AH, 09h
    INT 21h
    
    LEA DX, in_text_buf
    MOV AH, 0Ah
    INT 21h
    
    ; String Copy & Pad
    MOV AX, current_menu_count
    MOV CX, 16
    MUL CX
    LEA DI, menu_names
    ADD DI, AX      
    
    LEA SI, in_text_buf
    MOV CL, [SI+1]  
    XOR CH, CH
    
    PUSH CX         
    ADD SI, 2       
    REP MOVSB
    
    POP CX          
    MOV BX, 15
    SUB BX, CX      
    CMP BX, 0
    JLE AD_TERM     
    
    MOV CX, BX
    MOV AL, ' '
    REP STOSB       
    
AD_TERM:
    MOV AL, '$'
    MOV [DI], AL    
    
    LEA DX, msg_enter_price
    MOV AH, 09h
    INT 21h
    CALL GET_NUMBER
    
    MOV BX, current_menu_count
    SHL BX, 1
    MOV menu_prices[BX], AX
    
    INC current_menu_count
    LEA DX, msg_added
    MOV AH, 09h
    INT 21h
    CALL WAIT_KEY
    JMP ADMIN_LOOP

AD_DEL:
    CMP current_menu_count, 0
    JE AD_FULL
    DEC current_menu_count
    JMP ADMIN_LOOP

AD_FULL:
    LEA DX, msg_full
    MOV AH, 09h
    INT 21h
    CALL WAIT_KEY
    JMP ADMIN_LOOP

AD_RET:
    RET
ADMIN_MENU ENDP

; ================= AUTH SYSTEM =================
LOGIN_SYSTEM PROC
AUTH_LOOP:
    ; Visuals: Blue Background
    MOV BH, COL_LOGIN
    CALL CLEAR_SCREEN_VAR
    
    ; Draw Box Title (Pseudo)
    MOV AH, 02h
    MOV DX, 0200h
    INT 10h

    LEA DX, str_login_menu
    MOV AH, 09h
    INT 21h
    
    MOV AH, 01h
    INT 21h
    
    CMP AL, '1'
    JE DO_REG
    CMP AL, '2'
    JE DO_LOG
    CMP AL, '3'
    JE DO_EXIT2
    JMP AUTH_LOOP

DO_EXIT2:
    MOV AH, 4Ch
    INT 21h
DO_REG:
    LEA DX, msg_reg_user
    MOV AH, 09h
    INT 21h
    LEA DX, in_user_buf
    MOV AH, 0Ah
    INT 21h
    
    LEA DX, msg_reg_pass
    MOV AH, 09h
    INT 21h
    LEA DX, in_pass_buf
    MOV AH, 0Ah
    INT 21h
    
    MOV AX, user_count
    MOV BX, 34
    MUL BX
    MOV DI, AX
    LEA SI, in_user_buf
    LEA BX, users_list
    ADD BX, DI
    MOV DI, BX
    MOV CX, 34
    CLD
    REP MOVSB
    
    MOV AX, user_count
    MOV BX, 34
    MUL BX
    MOV DI, AX
    LEA SI, in_pass_buf
    LEA BX, pass_list
    ADD BX, DI
    MOV DI, BX
    MOV CX, 34
    REP MOVSB
    
    INC user_count
    
    LEA DX, msg_reg_ok
    MOV AH, 09h
    INT 21h
    CALL WAIT_KEY
    JMP AUTH_LOOP

DO_LOG:
    LEA DX, msg_log_user
    MOV AH, 09h
    INT 21h
    LEA DX, in_user_buf
    MOV AH, 0Ah
    INT 21h
    
    LEA DX, msg_log_pass
    MOV AH, 09h
    INT 21h
    LEA DX, in_pass_buf
    MOV AH, 0Ah
    INT 21h
    
    MOV CX, user_count
    CMP CX, 0
    JE LOG_FAIL
    MOV BX, 0

CHECK_USER:
    PUSH CX
    PUSH BX
    
    MOV AX, BX
    MOV DX, 34
    MUL DX
    MOV DI, AX 

    LEA SI, in_user_buf
    MOV AL, [SI+1]
    LEA BX, users_list
    ADD BX, DI
    CMP AL, [BX+1]
    JNE CHECK_NEXT

    MOV CL, [SI+1]
    XOR CH, CH
    ADD SI, 2
    ADD BX, 2
    MOV DI, BX
    REPE CMPSB
    JNE CHECK_NEXT
    
    POP BX
    PUSH BX 
    MOV AX, BX
    MOV DX, 34
    MUL DX
    MOV DI, AX 
    
    LEA SI, in_pass_buf
    MOV AL, [SI+1]
    LEA BX, pass_list
    ADD BX, DI
    CMP AL, [BX+1]
    JNE CHECK_NEXT_RESTORE
    
    MOV CL, [SI+1]
    XOR CH, CH
    ADD SI, 2
    ADD BX, 2
    MOV DI, BX
    REPE CMPSB
    JNE CHECK_NEXT_RESTORE
    
    POP BX
    POP CX
    RET ; Success Return

CHECK_NEXT:
    POP BX
    POP CX
    INC BX
    LOOP CHECK_USER
    JMP LOG_FAIL

CHECK_NEXT_RESTORE:
    POP BX
    POP CX
    INC BX
    DEC CX
    CMP CX, 0
    JNE CHECK_USER
    JMP LOG_FAIL

LOG_FAIL:
    ; Visual Error
    MOV BH, COL_ERROR
    CALL CLEAR_SCREEN_VAR
    MOV AH, 02h
    MOV DX, 050Ah
    INT 10h

    LEA DX, msg_fail
    MOV AH, 09h
    INT 21h
    CALL WAIT_KEY
    JMP AUTH_LOOP

DO_EXIT:
    MOV AH, 4Ch
    INT 21h
LOGIN_SYSTEM ENDP

; ================= UTILITIES =================

; Clears screen with color in BH
CLEAR_SCREEN_VAR PROC
    MOV AH, 06h
    MOV AL, 0
    MOV CX, 0000h
    MOV DX, 184Fh
    INT 10h
    
    MOV AH, 02h
    MOV BH, 0
    MOV DX, 0
    INT 10h
    RET
CLEAR_SCREEN_VAR ENDP

; Paints an area
; BH = Color, CX = TopLeft, DX = BotRight
PAINT_AREA PROC
    MOV AH, 06h
    MOV AL, 0   ; Scroll 0 lines (paint)
    INT 10h
    RET
PAINT_AREA ENDP

WAIT_KEY PROC
    MOV AH, 07h
    INT 21h
    RET
WAIT_KEY ENDP

GET_NUMBER PROC
    LEA DX, in_num_buf
    MOV AH, 0Ah
    INT 21h
    
    LEA SI, in_num_buf
    MOV CL, [SI+1]
    CMP CL, 0
    JE GN_ZERO
    
    XOR CH, CH
    MOV BX, 0
    ADD SI, 2
    MOV AX, 0

CONVERT_LOOP:
    MOV DX, 10
    MUL DX
    MOV BX, AX
    MOV AL, [SI]
    SUB AL, '0'
    XOR AH, AH
    ADD BX, AX
    MOV AX, BX
    INC SI
    LOOP CONVERT_LOOP
    RET
    
GN_ZERO:
    MOV AX, 0
    RET
GET_NUMBER ENDP

PRINT_NUM PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX

    CMP AX, 0
    JNE START_PRINT
    MOV DL, '0'
    MOV AH, 02h
    INT 21h
    JMP END_PRINT

START_PRINT:
    MOV CX, 0
    MOV BX, 10
PRINT_LOOP:
    XOR DX, DX
    DIV BX
    PUSH DX
    INC CX
    CMP AX, 0
    JNE PRINT_LOOP

PRINT_STACK:
    POP DX
    ADD DL, '0'
    MOV AH, 02h
    INT 21h
    LOOP PRINT_STACK

END_PRINT:
    POP DX
    POP CX
    POP BX
    POP AX
    RET
PRINT_NUM ENDP

END MAIN