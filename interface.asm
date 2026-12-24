
bits 16
org 100h

HORIZONTAL_TICK_DELAY equ 3 ; about 0.16 seconds per horizontal cell
VERTICAL_TICK_DELAY equ 6   ; slower vertical travel, about 0.33 seconds per row
MAX_SNAKE_LENGTH equ 16

; ==========================================
; PANDORA SNAKE
; Interface & Design Module
; NASM 16-bit DOS .COM
; ==========================================

%macro PRINT 5
    push ax
    push bx
    push cx
    push dx
    push bp
    push es
    mov ax, cs
    mov es, ax
    mov bp, %4
    mov cx, %5
    mov dh, %1
    mov dl, %2
    mov bh, 00h
    mov bl, %3
    mov al, 01h
    mov ah, 13h
    int 10h
    pop es
    pop bp
    pop dx
    pop cx
    pop bx
    pop ax
%endmacro

; Center a string on the 80-column text screen.
%macro PRINT_CENTER 4
    PRINT %1, (80 - %4) / 2, %2, %3, %4
%endmacro

; ==========================================
; PROGRAM START
; ==========================================

start:
    mov byte [selection], 0

; ==========================================
; DRAW MAIN MENU - CENTERED
; ==========================================

draw_menu:
    mov ax, 0003h
    int 10h

    ; Keep the complete menu block balanced around the screen center.
    PRINT_CENTER 5, 0Bh, title, title_len
    PRINT_CENTER 7, 03h, subtitle, subtitle_len
    PRINT_CENTER 10, 0Bh, menu, menu_len

    ; Start Game option
    cmp byte [selection], 0
    jne start_unselected

    PRINT_CENTER 12, 0Ah, start_text, start_len
    jmp draw_exit

start_unselected:
    PRINT_CENTER 12, 0Bh, start_text, start_len

draw_exit:
    cmp byte [selection], 1
    jne exit_unselected

    PRINT_CENTER 14, 0Ah, exit_text, exit_len
    jmp draw_instructions

exit_unselected:
    PRINT_CENTER 14, 0Ch, exit_text, exit_len

draw_instructions:
    PRINT_CENTER 17, 0Bh, instruction, instruction_len
    PRINT_CENTER 19, 03h, controls, controls_len

; ==========================================
; KEYBOARD INPUT
; ==========================================

keyboard:
    mov ah, 00h
    int 16h

    ; ESC
    cmp al, 27
    je exit_game

    ; ENTER
    cmp al, 13
    je select_option

    ; UP arrow
    cmp ah, 48h
    je move_up

    ; DOWN arrow
    cmp ah, 50h
    je move_down

    jmp keyboard

; ==========================================
; MENU NAVIGATION
; ==========================================

move_up:
    cmp byte [selection], 0
    je keyboard

    mov byte [selection], 0
    jmp draw_menu

move_down:
    cmp byte [selection], 1
    je keyboard

    mov byte [selection], 1
    jmp draw_menu

; ==========================================
; SELECT MENU OPTION
; ==========================================

select_option:
    cmp byte [selection], 0
    je start_game

    jmp exit_game

; ==========================================
; START GAME
; ==========================================

start_game:
    call InitGame
    call DrawScreen
    call DrawBorder
    call DrawSnake
    PRINT_CENTER 22, 0Bh, game_controls, game_controls_len

    ; Seed the BIOS timer so movement advances at a steady tick rate.
    mov ah, 00h
    int 1Ah
    mov [last_tick], dx

    call GameLoop
    mov byte [selection], 0
    jmp draw_menu

; ==========================================
; INIT GAME VARIABLES
; ==========================================

InitGame:
    ; Initialize score
    mov word [score], 0

    ; Initial snake position
    ; Center of the playable interior (columns 6-73, rows 5-19).
    mov byte [snake_length], 4
    mov byte [snake_x], 40
    mov byte [snake_x+1], 39
    mov byte [snake_x+2], 38
    mov byte [snake_x+3], 37
    mov byte [snake_y], 12
    mov byte [snake_y+1], 12
    mov byte [snake_y+2], 12
    mov byte [snake_y+3], 12
    mov byte [direction], 0       ; 0=right, 1=down, 2=left, 3=up

    ; Initial game status
    mov byte [game_status], 0

    ; Board dimensions
    mov byte [board_left], 5
    mov byte [board_right], 74
    mov byte [board_top], 4
    mov byte [board_bottom], 20

    ret

; ==========================================
; GAME LOOP (keyboard movement and body following)
; ==========================================

GameLoop:
game_tick:
    ; Consume at most one pending key per tick.
    mov ah, 01h
    int 16h
    jz move_snake
    mov ah, 00h
    int 16h

    cmp al, 27                 ; ESC returns to the menu
    je game_done
    cmp ah, 48h                ; Up arrow
    je direction_up
    cmp ah, 50h                ; Down arrow
    je direction_down
    cmp ah, 4Bh                ; Left arrow
    je direction_left
    cmp ah, 4Dh                ; Right arrow
    je direction_right
    jmp move_snake

direction_up:
    cmp byte [direction], 1       ; reject direct reversal
    je move_snake
    mov byte [direction], 3
    jmp move_snake
direction_down:
    cmp byte [direction], 3
    je move_snake
    mov byte [direction], 1
    jmp move_snake
direction_left:
    cmp byte [direction], 0
    je move_snake
    mov byte [direction], 2
    jmp move_snake
direction_right:
    cmp byte [direction], 2
    je move_snake
    mov byte [direction], 0

move_snake:
    ; Erase the tail, then shift each body segment into its predecessor's cell.
    xor ax, ax
    mov al, [snake_length]
    dec ax
    mov si, ax
    mov ah, 02h
    xor bh, bh
    mov dh, [snake_y+si]
    mov dl, [snake_x+si]
    int 10h
    mov ah, 09h
    mov al, ' '
    xor bh, bh
    mov bl, 00h
    mov cx, 1
    int 10h

shift_body:
    cmp si, 0
    je body_shifted
    mov di, si
    dec di
    mov al, [snake_x+di]
    mov [snake_x+si], al
    mov al, [snake_y+di]
    mov [snake_y+si], al
    dec si
    jmp shift_body

body_shifted:
    cmp byte [direction], 0
    jne check_down
    inc byte [snake_x]
    jmp check_collision
check_down:
    cmp byte [direction], 1
    jne check_left
    inc byte [snake_y]
    jmp check_collision
check_left:
    cmp byte [direction], 2
    jne move_upward
    dec byte [snake_x]
    jmp check_collision
move_upward:
    dec byte [snake_y]

check_collision:
    ; Playable cells: x=6..73, y=5..19.
    cmp byte [snake_x], 6
    jb game_over
    cmp byte [snake_x], 73
    ja game_over
    cmp byte [snake_y], 5
    jb game_over
    cmp byte [snake_y], 19
    ja game_over

    call DrawSnake
    mov bp, HORIZONTAL_TICK_DELAY
    cmp byte [direction], 1
    je use_vertical_delay
    cmp byte [direction], 3
    jne wait_next_tick
use_vertical_delay:
    mov bp, VERTICAL_TICK_DELAY
wait_next_tick:
    mov ah, 00h
    int 1Ah
    cmp dx, [last_tick]
    je wait_next_tick
    mov [last_tick], dx
    dec bp
    jnz wait_next_tick
    jmp game_tick

game_over:
    ; Clear the old controls text so the game-over message is readable.
    PRINT 22, 0, 07h, blank_line, blank_line_len
    PRINT_CENTER 22, 0Ch, game_over_text, game_over_text_len
    mov ah, 00h
    int 16h
game_done:
    ret

; ==========================================
; DRAW GAME SCREEN
; ==========================================

DrawScreen:
    mov ax, 0003h
    int 10h

    PRINT_CENTER 1, 0Bh, game_title, game_title_len
    PRINT 2, 2, 0Ah, score_label, score_label_len

    ret

; ==========================================
; DRAW GAME BORDER
; ==========================================

DrawBorder:

    ; Top horizontal line
    mov dh, 4
    mov dl, 5
    mov cx, 70
    mov al, 0CDh
    mov bl, 0Bh
    call DrawHorizontal

    ; Bottom horizontal line
    mov dh, 20
    mov dl, 5
    mov cx, 70
    mov al, 0CDh
    mov bl, 0Bh
    call DrawHorizontal

    ; Left vertical line
    mov dh, 5
    mov dl, 5
    mov cx, 15
    mov al, 0BAh
    mov bl, 0Bh
    call DrawVertical

    ; Right vertical line
    mov dh, 5
    mov dl, 74
    mov cx, 15
    mov al, 0BAh
    mov bl, 0Bh
    call DrawVertical

    ; Top-left corner
    mov dh, 4
    mov dl, 5
    mov al, 0C9h
    call DrawChar

    ; Top-right corner
    mov dh, 4
    mov dl, 74
    mov al, 0BBh
    call DrawChar

    ; Bottom-left corner
    mov dh, 20
    mov dl, 5
    mov al, 0C8h
    call DrawChar

    ; Bottom-right corner
    mov dh, 20
    mov dl, 74
    mov al, 0BCh
    call DrawChar

    ret

; ==========================================
; DRAW SNAKE HEAD AND BODY
; ==========================================

DrawSnake:
    push ax
    push bx
    push cx
    push dx
    push si
    xor si, si
    xor cx, cx
    mov cl, [snake_length]
draw_snake_loop:
    mov ah, 02h
    xor bh, bh
    mov dh, [snake_y+si]
    mov dl, [snake_x+si]
    int 10h

    cmp si, 0
    jne draw_body_segment
    mov al, 'O'
    mov bl, 0Ah
    jmp write_snake_segment
draw_body_segment:
    mov al, 'o'
    mov bl, 0Bh
write_snake_segment:
    push cx
    mov ah, 09h
    xor bh, bh
    mov cx, 1
    int 10h
    pop cx
    inc si
    loop draw_snake_loop
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret

; ==========================================
; DRAW HORIZONTAL LINE
; ==========================================

DrawHorizontal:
    mov ah, 02h
    mov bh, 00h
    int 10h

    mov ah, 09h
    mov bh, 00h
    int 10h

    ret

; ==========================================
; DRAW VERTICAL LINE
; ==========================================

DrawVertical:
vertical_loop:
    mov ah, 02h
    mov bh, 00h
    int 10h

    push cx

    mov ah, 09h
    mov bh, 00h
    mov cx, 1
    int 10h

    pop cx

    inc dh
    loop vertical_loop

    ret

; ==========================================
; DRAW SINGLE CHARACTER
; ==========================================

DrawChar:
    mov ah, 02h
    mov bh, 00h
    int 10h

    mov ah, 09h
    mov bh, 00h
    mov cx, 1
    mov bl, 0Bh
    int 10h

    ret

; ==========================================
; EXIT GAME
; ==========================================

exit_game:
    mov ax, 4C00h
    int 21h

; ==========================================
; DATA SECTION
; ==========================================

selection db 0

; Game variables
score dw 0
last_tick dw 0
direction db 0

snake_length db 4
snake_x times MAX_SNAKE_LENGTH db 0
snake_y times MAX_SNAKE_LENGTH db 0

game_status db 0

; Board dimensions
board_left db 5
board_right db 74
board_top db 4
board_bottom db 20

; Main menu text
title db 'PANDORA SNAKE'
title_len equ $ - title

subtitle db 'WELCOME TO THE BIOLUMINESCENT WORLD'
subtitle_len equ $ - subtitle

menu db 'MAIN MENU'
menu_len equ $ - menu

start_text db '[ ENTER ]  START GAME'
start_len equ $ - start_text

exit_text db '[ ESC ]    EXIT GAME'
exit_len equ $ - exit_text

instruction db 'USE UP/DOWN ARROWS TO SELECT'
instruction_len equ $ - instruction

controls db 'ENTER = SELECT     ESC = EXIT'
controls_len equ $ - controls

; Game screen text
game_title db 'PANDORA SNAKE - GAME BOARD'
game_title_len equ $ - game_title

score_label db 'SCORE: 0000'
score_label_len equ $ - score_label

game_controls db 'ARROWS MOVE   ESC RETURNS TO MENU'
game_controls_len equ $ - game_controls

blank_line times 80 db ' '
blank_line_len equ $ - blank_line

game_over_text db 'GAME OVER - PRESS ANY KEY'
game_over_text_len equ $ - game_over_text
