; --------------------------------------------------------------------
; PROYECTO INTEGRADOR FINAL (3B): Compresor y Descompresor RLE + UART
; Archivo: pc/main.asm (Ensamblador x86-64 para UASM + GoLink)
; --------------------------------------------------------------------

extrn GetStdHandle: proc
extrn WriteConsoleA: proc
extrn CreateFileA: proc
extrn ReadFile: proc
extrn WriteFile: proc
extrn CloseHandle: proc
extrn GetCommState: proc
extrn SetCommState: proc
extrn SetCommTimeouts: proc
extrn Sleep: proc
extrn ExitProcess: proc

; --------------------------------------------------------------------
; MACRO (Unidad 3): Impresión rápida en consola
; --------------------------------------------------------------------
PRINT macro texto, longitud
    mov rcx, [hStdOut]
    lea rdx, texto
    mov r8, [longitud]
    lea r9, bytes_io
    mov qword ptr [rsp + 20h], 0
    call WriteConsoleA
endm

.data
    ; >>> COMPUERTA DONDE SALE EL ARDUINO <<<
    com_port        db '\\.\COM8', 0

    ; Nombres de archivos en disco
    file_orig       db 'original.txt', 0
    file_comp       db 'comprimido.rle', 0
    file_desc       db 'descomprimido.txt', 0

    ; Mensajes de consola
    msg_titulo      db '=== COMPRESOR / DESCOMPRESOR RLE (ASM x64 + ARDUINO) ===', 13, 10, 0
    msg_titulo_len  dq $ - msg_titulo - 1

    msg_orig        db 'Bytes originales:     ', 0
    msg_orig_len    dq $ - msg_orig - 1

    msg_comp        db 'Bytes comprimidos:    ', 0
    msg_comp_len    dq $ - msg_comp - 1

    msg_desc        db 'Bytes descomprimidos: ', 0
    msg_desc_len    dq $ - msg_desc - 1

    msg_ratio       db 'Ratio de compresion:  ', 0
    msg_ratio_len   dq $ - msg_ratio - 1

    msg_pct         db '%', 13, 10, 0
    msg_pct_len     dq $ - msg_pct - 1

    msg_ok          db 'Archivos comprimido.rle y descomprimido.txt generados.', 13, 10, 0
    msg_ok_len      dq $ - msg_ok - 1

    msg_uart_wait   db 'Enviando ratio al Arduino por UART...', 13, 10, 0
    msg_uart_w_len  dq $ - msg_uart_wait - 1

    msg_uart_ok     db 'Handshake Arduino OK (K recibido). Revisa los LEDs en binario!', 13, 10, 0
    msg_uart_ok_len dq $ - msg_uart_ok - 1

    msg_uart_err    db 'Aviso: No se pudo abrir el puerto COM o Arduino no respondio.', 13, 10, 0
    msg_uart_e_len  dq $ - msg_uart_err - 1

    msg_err         db 'Error: No se encontro original.txt en la carpeta.', 13, 10, 0
    msg_err_len     dq $ - msg_err - 1

    newline         db 13, 10, 0
    newline_len     dq $ - newline - 1

    ; Descriptores (Handles) y métricas
    hStdOut         dq 0
    hArchivo        dq 0
    hSerial         dq 0
    bytes_io        dq 0

    tam_original    dq 0
    tam_comprimido  dq 0
    tam_descomp     dq 0
    ratio_pct       dq 0

    ; Buffers para UART (1 byte TX y 1 byte RX) + estructuras Win32
    uart_tx_byte    db 0
    uart_rx_byte    db 0
    dcb             db 28 dup(0)    ; Estructura DCB (28 bytes)
    timeouts        dd 50, 10, 1000, 10, 1000 ; COMMTIMEOUTS (1000 ms espera)

    ; Buffers de archivos en memoria
    buf_original    db 8192 dup(0)
    buf_comprimido  db 16384 dup(0)
    buf_descomp     db 8192 dup(0)
    buf_num         db 24 dup(0)

.code
main proc
    sub rsp, 38h

    ; 1. Obtener handle de consola
    mov rcx, -11
    call GetStdHandle
    mov [hStdOut], rax

    PRINT msg_titulo, msg_titulo_len

    ; ----------------------------------------------------------------
    ; PASO A: Abrir y leer 'original.txt'
    ; ----------------------------------------------------------------
    lea rcx, file_orig
    mov rdx, 80000000h              ; GENERIC_READ
    mov r8, 1                       ; FILE_SHARE_READ
    xor r9, r9
    mov qword ptr [rsp + 20h], 3    ; OPEN_EXISTING
    mov qword ptr [rsp + 28h], 80h  ; FILE_ATTRIBUTE_NORMAL
    mov qword ptr [rsp + 30h], 0
    call CreateFileA

    cmp rax, -1
    je error_archivo
    mov [hArchivo], rax

    mov rcx, [hArchivo]
    lea rdx, buf_original
    mov r8, 8192
    lea r9, tam_original
    mov qword ptr [rsp + 20h], 0
    call ReadFile

    mov rcx, [hArchivo]
    call CloseHandle

    ; ----------------------------------------------------------------
    ; PASO B: Comprimir en memoria y guardar 'comprimido.rle'
    ; ----------------------------------------------------------------
    lea rcx, buf_original
    mov rdx, [tam_original]
    lea r8, buf_comprimido
    call comprimir_rle
    mov [tam_comprimido], rax

    lea rcx, file_comp
    mov rdx, 40000000h              ; GENERIC_WRITE
    xor r8, r8
    xor r9, r9
    mov qword ptr [rsp + 20h], 2    ; CREATE_ALWAYS
    mov qword ptr [rsp + 28h], 80h
    mov qword ptr [rsp + 30h], 0
    call CreateFileA
    mov [hArchivo], rax

    mov rcx, [hArchivo]
    lea rdx, buf_comprimido
    mov r8, [tam_comprimido]
    lea r9, bytes_io
    mov qword ptr [rsp + 20h], 0
    call WriteFile

    mov rcx, [hArchivo]
    call CloseHandle

    ; ----------------------------------------------------------------
    ; PASO C: Descomprimir y guardar 'descomprimido.txt'
    ; ----------------------------------------------------------------
    lea rcx, buf_comprimido
    mov rdx, [tam_comprimido]
    lea r8, buf_descomp
    call descomprimir_rle
    mov [tam_descomp], rax

    lea rcx, file_desc
    mov rdx, 40000000h              ; GENERIC_WRITE
    xor r8, r8
    xor r9, r9
    mov qword ptr [rsp + 20h], 2    ; CREATE_ALWAYS
    mov qword ptr [rsp + 28h], 80h
    mov qword ptr [rsp + 30h], 0
    call CreateFileA
    mov [hArchivo], rax

    mov rcx, [hArchivo]
    lea rdx, buf_descomp
    mov r8, [tam_descomp]
    lea r9, bytes_io
    mov qword ptr [rsp + 20h], 0
    call WriteFile

    mov rcx, [hArchivo]
    call CloseHandle

    ; ----------------------------------------------------------------
    ; PASO D: Calcular Ratio = (tam_comprimido * 100) / tam_original
    ; ----------------------------------------------------------------
    mov rax, [tam_original]
    test rax, rax
    jz mostrar_resultados

    mov rax, [tam_comprimido]
    mov rbx, 100
    mul rbx
    div qword ptr [tam_original]
    mov [ratio_pct], rax

mostrar_resultados:
    PRINT msg_orig, msg_orig_len
    mov rcx, [tam_original]
    call imprimir_numero
    PRINT newline, newline_len

    PRINT msg_comp, msg_comp_len
    mov rcx, [tam_comprimido]
    call imprimir_numero
    PRINT newline, newline_len

    PRINT msg_desc, msg_desc_len
    mov rcx, [tam_descomp]
    call imprimir_numero
    PRINT newline, newline_len

    PRINT msg_ratio, msg_ratio_len
    mov rcx, [ratio_pct]
    call imprimir_numero
    PRINT msg_pct, msg_pct_len

    PRINT msg_ok, msg_ok_len

    ; ----------------------------------------------------------------
    ; PASO E: Enviar ratio por UART al Arduino y esperar Handshake
    ; ----------------------------------------------------------------
    call enviar_uart_arduino
    jmp salir

error_archivo:
    PRINT msg_err, msg_err_len

salir:
    xor ecx, ecx
    call ExitProcess
main endp

; ====================================================================
; PROCEDIMIENTO: enviar_uart_arduino
; Abre el puerto COM, configura 9600 8N1, envía ratio_pct y lee 'K'
; ====================================================================
enviar_uart_arduino proc
    push rbx
    sub rsp, 40h                    ; Mantiene pila alineada a 16 bytes

    PRINT msg_uart_wait, msg_uart_w_len

    ; 1. Abrir puerto COM con lectura y escritura
    lea rcx, com_port
    mov rdx, 0C0000000h             ; GENERIC_READ | GENERIC_WRITE
    xor r8, r8                      ; Acceso exclusivo (0)
    xor r9, r9
    mov qword ptr [rsp + 20h], 3    ; OPEN_EXISTING
    mov qword ptr [rsp + 28h], 0
    mov qword ptr [rsp + 30h], 0
    call CreateFileA

    cmp rax, -1
    je uart_fallo
    mov [hSerial], rax

    ; 2. Configurar velocidad 9600 baudios, 8N1 en estructura DCB
    mov dword ptr [dcb], 28         ; DCBlength = 28 bytes
    mov rcx, [hSerial]
    lea rdx, dcb
    call GetCommState

    mov dword ptr [dcb + 4], 9600   ; BaudRate = 9600
    mov byte ptr [dcb + 18], 8      ; ByteSize = 8 bits
    mov byte ptr [dcb + 19], 0      ; Parity   = NOPARITY (0)
    mov byte ptr [dcb + 20], 0      ; StopBits = ONESTOPBIT (0)

    mov rcx, [hSerial]
    lea rdx, dcb
    call SetCommState

    ; 3. Configurar tiempos de espera (1 segundo)
    mov rcx, [hSerial]
    lea rdx, timeouts
    call SetCommTimeouts

    ; 4. Esperar 2000 ms a que el Arduino termine de reiniciar tras abrir COM
    mov rcx, 2000
    call Sleep

    ; 5. Transmitir 1 byte con el valor de ratio_pct
    mov al, byte ptr [ratio_pct]
    mov [uart_tx_byte], al

    mov rcx, [hSerial]
    lea rdx, uart_tx_byte
    mov r8, 1
    lea r9, bytes_io
    mov qword ptr [rsp + 20h], 0
    call WriteFile

    ; 6. Leer 1 byte de respuesta (Handshake 'K' desde el Arduino)
    mov byte ptr [uart_rx_byte], 0
    mov rcx, [hSerial]
    lea rdx, uart_rx_byte
    mov r8, 1
    lea r9, bytes_io
    mov qword ptr [rsp + 20h], 0
    call ReadFile

    ; Cerrar puerto serie antes de evaluar
    mov rcx, [hSerial]
    call CloseHandle

    ; Verificar si el Arduino respondió 'K'
    cmp byte ptr [uart_rx_byte], 'K'
    jne uart_fallo

    PRINT msg_uart_ok, msg_uart_ok_len
    jmp uart_fin

uart_fallo:
    PRINT msg_uart_err, msg_uart_e_len

uart_fin:
    add rsp, 40h
    pop rbx
    ret
enviar_uart_arduino endp

; ====================================================================
; PROCEDIMIENTO: comprimir_rle
; ====================================================================
comprimir_rle proc
    push rsi
    push rdi
    push rbx

    mov rsi, rcx
    mov rdi, r8
    mov rbx, rdx
    xor rax, rax

rle_siguiente_grupo:
    test rbx, rbx
    jz rle_terminar

    mov dl, byte ptr [rsi]
    mov cl, 1
    inc rsi
    dec rbx

rle_contar_repetidos:
    test rbx, rbx
    jz rle_escribir_par
    cmp cl, 255
    je rle_escribir_par
    cmp byte ptr [rsi], dl
    jne rle_escribir_par

    inc cl
    inc rsi
    dec rbx
    jmp rle_contar_repetidos

rle_escribir_par:
    mov byte ptr [rdi], cl
    inc rdi
    mov byte ptr [rdi], dl
    inc rdi
    add rax, 2
    jmp rle_siguiente_grupo

rle_terminar:
    pop rbx
    pop rdi
    pop rsi
    ret
comprimir_rle endp

; ====================================================================
; PROCEDIMIENTO: descomprimir_rle
; ====================================================================
descomprimir_rle proc
    push rsi
    push rdi
    push rbx

    mov rsi, rcx
    mov rdi, r8
    mov rbx, rdx
    xor rax, rax

dec_siguiente_par:
    cmp rbx, 2
    jb dec_terminar

    movzx rcx, byte ptr [rsi]
    mov dl, byte ptr [rsi + 1]
    add rsi, 2
    sub rbx, 2

dec_repetir_char:
    test rcx, rcx
    jz dec_siguiente_par
    mov byte ptr [rdi], dl
    inc rdi
    inc rax
    dec rcx
    jmp dec_repetir_char

dec_terminar:
    pop rbx
    pop rdi
    pop rsi
    ret
descomprimir_rle endp

; ====================================================================
; PROCEDIMIENTO: imprimir_numero
; ====================================================================
imprimir_numero proc
    push rbx
    push rsi
    sub rsp, 28h

    mov rax, rcx
    lea rsi, buf_num
    add rsi, 22
    mov byte ptr [rsi + 1], 0
    xor rcx, rcx
    mov rbx, 10

conv_digito:
    xor rdx, rdx
    div rbx
    add dl, '0'
    mov byte ptr [rsi], dl
    dec rsi
    inc rcx
    test rax, rax
    jnz conv_digito

    inc rsi
    mov r8, rcx
    mov rdx, rsi
    mov rcx, [hStdOut]
    lea r9, bytes_io
    mov qword ptr [rsp + 20h], 0
    call WriteConsoleA

    add rsp, 28h
    pop rsi
    pop rbx
    ret
imprimir_numero endp

end main