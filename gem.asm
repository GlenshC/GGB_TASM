.MODEL SMALL
.STACK 100H

.DATA
    ; The name of the file to open. Changed to 8.3 standard and all caps.
    FILENAME    DB "READTEST.TXT", 0   ; File name string, must be 0-terminated (ASCIIZ)
    
    FHANDLE     DW ?                    ; Storage for the file handle (returned by DOS on open)
    BUFFER_SIZE EQU 512                 ; Maximum number of bytes to read
    
    ; Buffer to hold the file content. Initialized with space characters.
    FBUFFER     DB BUFFER_SIZE DUP (' ') 
    
    MSG_SUCCESS DB "--- Content of READTEST.TXT ---", 0DH, 0AH, '$' ; 0DH=CR, 0AH=LF
    MSG_END     DB 0DH, 0AH, "--- End of File ---", 0DH, 0AH, '$'
    
    ; Updated error message to prompt for the code
    MSG_ERROR   DB "ERROR: Could not find or read READTEST.TXT. DOS Error Code: ", '$'

.CODE
MAIN PROC
    ; Initialize the Data Segment Register
    MOV AX, @DATA
    MOV DS, AX

    ; --- 1. Open File ---
    ; DOS Function AH=3DH: Open a file (AL=00h for read-only)
    LEA DX, FILENAME
    MOV AL, 00H
    MOV AH, 3DH
    INT 21H

    JC OPEN_ERROR       ; Jump if the Carry Flag (CF) is set (indicates an error)
    MOV [FHANDLE], AX   ; Store the 16-bit file handle returned in AX

    ; --- 2. Read File Content ---
    ; DOS Function AH=3FH: Read from a file or device
    MOV BX, [FHANDLE]   ; Load the file handle
    MOV CX, BUFFER_SIZE ; Request to read up to 512 bytes
    LEA DX, FBUFFER     ; Set buffer address
    MOV AH, 3FH
    INT 21H

    JC READ_ERROR       ; Jump if a read error occurred

    ; AX now contains the actual number of bytes read (BYTES_READ)
    MOV SI, AX          ; Store BYTES_READ in SI
    
    ; Check if any content was read
    CMP SI, 0
    JE CLOSE_FILE       ; If 0 bytes read, skip display and just close

    ; Manually place the '$' string terminator after the last byte read.
    LEA BX, FBUFFER
    ADD BX, SI          ; BX now points to FBUFFER + BYTES_READ
    MOV BYTE PTR [BX], '$' ; Place the string terminator

    ; --- 3. Display Content ---
    
    ; Display success message
    LEA DX, MSG_SUCCESS
    MOV AH, 09H
    INT 21H
    
    ; Display the file content buffer
    LEA DX, FBUFFER
    MOV AH, 09H
    INT 21H
    
    ; Display end message
    LEA DX, MSG_END
    MOV AH, 09H
    INT 21H

CLOSE_FILE:
    ; --- 4. Close File ---
    ; DOS Function AH=3EH: Close file
    MOV BX, [FHANDLE]
    MOV AH, 3EH
    INT 21H
    JMP EXIT

OPEN_ERROR:
READ_ERROR:
    ; Error occurred. AL contains the DOS error code (e.g., 02h for File Not Found)
    
    ; 1. Display base error message
    push ax

    LEA DX, MSG_ERROR
    MOV AH, 09H
    INT 21H
    
    pop ax
    ; 2. Convert AL (error code) to ASCII and display (assuming error code < 10)
    MOV DL, AL          ; Move error code to DL
    ADD DL, '0'         ; Convert the number (2, 3, or 5) to its ASCII character ('2', '3', or '5')
    MOV AH, 02H         ; DOS Function 02h: Display Character in DL
    INT 21H

    ; 3. Print newline
    MOV DL, 0DH         ; Carriage Return
    MOV AH, 02H
    INT 21H
    MOV DL, 0AH         ; Line Feed
    MOV AH, 02H
    INT 21H
    
EXIT:
    ; --- 5. Terminate Program ---
    ; DOS Function AH=4CH: Exit with return code
    MOV AL, 00H
    MOV AH, 4CH
    INT 21H
MAIN ENDP
END MAIN