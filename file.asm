
.286
.model small
.stack 100h
.data
filename db 'test.txt',0   ; ASCIIZ filename
buffer   db 128 dup('$')     ; buffer for file contents
msg      db 'File read complete.$'
msg_err db 'Error opening/reading file.$'
msg0 db "smaller$"
msg1 db "bigger$"
filehandle dw 0

.code
f_print MACRO string
    mov ah, 09h
    lea dx, string
    int 21h
ENDM
start:
    mov ax, @data
    mov ds, ax

    ; Open file
    mov ah, 3Dh
    mov al, 0          ; read-only
    lea dx, filename
    int 21h
    jc file_error      ; CF=1 if error
    mov [filehandle], ax         ; file handle

    ; Read file
    mov ah, 3Fh
    mov bx, [filehandle]
    mov cx, 128        ; bytes to read
    lea dx, buffer
    int 21h
    jc file_error
    
    f_print buffer

    ; Close file
    mov ah, 3Eh
    int 21h

    ; Print success message
    mov ah, 9
    mov dx, offset msg
    int 21h

    ; Exit
    mov ah, 4Ch
    int 21h

file_error:
    mov ah, 9
    mov dx, offset msg_err
    int 21h

    mov ah, 59h
    mov bx, 0
    int 21h
    cmp ax, 2
    jg bigger
    f_print msg0
    jmp done 
bigger:
    f_print msg1
done:
    
    mov ah, 4Ch
    int 21h

end start