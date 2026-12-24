bits 16
org 100h

GRID_W equ 38
GRID_H equ 19
MAX_LEN equ 180
CELL equ 8
H_DELAY equ 2
V_DELAY equ 4

%macro PRINT 5
    push ax
    push bx
    push cx
    push dx
    push bp
    push es
    push si
    mov ax, cs
    mov es, ax
    mov bp, %4
    mov cx, %5
    mov dh, %1
    mov dl, %2
    mov bh, 0
    mov bl, %3
    mov al, 1
    mov ah, 13h
    int 10h
    pop si
    pop es
    pop bp
    pop dx
    pop cx
    pop bx
    pop ax
%endmacro
%macro CENTER 4
    PRINT %1, (80-%4)/2, %2, %3, %4
%endmacro

start:
    mov ax, cs
    mov ds, ax
    mov byte [selection], 0
menu_draw:
    mov ax, 0003h
    int 10h
    CENTER 5,0Bh,title,title_len
    CENTER 7,03h,subtitle,subtitle_len
    CENTER 10,0Bh,menu_title,menu_title_len
    cmp byte [selection],0
    jne menu_start_dim
    CENTER 12,0Ah,start_text,start_len
    jmp menu_exit
menu_start_dim:
    CENTER 12,0Bh,start_text,start_len
menu_exit:
    cmp byte [selection],1
    jne menu_exit_dim
    CENTER 14,0Ah,exit_text,exit_len
    jmp menu_help
menu_exit_dim:
    CENTER 14,0Ch,exit_text,exit_len
menu_help:
    CENTER 17,0Bh,instructions,instructions_len
    CENTER 19,03h,controls,controls_len
menu_keys:
    xor ah,ah
    int 16h
    cmp al,27
    je exit_program
    cmp al,13
    je choose_item
    cmp ah,48h
    je menu_up
    cmp ah,50h
    je menu_down
    jmp menu_keys
menu_up:
    mov byte [selection],0
    jmp menu_draw
menu_down:
    mov byte [selection],1
    jmp menu_draw
choose_item:
    cmp byte [selection],1
    je exit_program
    jmp game_start

; Gameplay in VGA mode 13h. Return to menu with Esc.
game_start:
    call init_game
    mov ax,0013h
    int 10h
    mov ax,0A000h
    mov es,ax
    mov ah,00h
    int 1Ah
    mov [last_tick],dx
    call draw_game

game_loop:
    mov ah,01h
    int 16h
    jz game_move
    xor ah,ah
    int 16h
    cmp al,27
    je game_return
    cmp ah,48h
    je key_up
    cmp ah,50h
    je key_down
    cmp ah,4Bh
    je key_left
    cmp ah,4Dh
    je key_right
    jmp game_move
key_up:
    cmp byte [direction],1
    je game_move
    mov byte [direction],3
    jmp game_move
key_down:
    cmp byte [direction],3
    je game_move
    mov byte [direction],1
    jmp game_move
key_left:
    cmp byte [direction],0
    je game_move
    mov byte [direction],2
    jmp game_move
key_right:
    cmp byte [direction],2
    je game_move
    mov byte [direction],0

game_move:
    xor ax,ax
    mov al,[snake_len]
    dec ax
    mov si,ax
    mov al,[snake_x+si]
    mov [tail_x],al
    mov al,[snake_y+si]
    mov [tail_y],al
shift_loop:
    cmp si,0
    je shifted
    mov di,si
    dec di
    mov al,[snake_x+di]
    mov [snake_x+si],al
    mov al,[snake_y+di]
    mov [snake_y+si],al
    dec si
    jmp shift_loop
shifted:
    cmp byte [direction],0
    jne move_down
    inc byte [snake_x]
    jmp check_wall
move_down:
    cmp byte [direction],1
    jne move_left
    inc byte [snake_y]
    jmp check_wall
move_left:
    cmp byte [direction],2
    jne move_up
    dec byte [snake_x]
    jmp check_wall
move_up:
    dec byte [snake_y]
check_wall:
    cmp byte [snake_x],GRID_W
    jae game_over
    cmp byte [snake_y],GRID_H
    jae game_over
    mov bx,1
    xor cx,cx
    mov cl,[snake_len]
    dec cx
self_check:
    jcxz check_food
    mov al,[snake_x]
    cmp al,[snake_x+bx]
    jne self_next
    mov al,[snake_y]
    cmp al,[snake_y+bx]
    je game_over
self_next:
    inc bx
    loop self_check
check_food:
    mov al,[snake_x]
    cmp al,[food_x]
    jne food_done
    mov al,[snake_y]
    cmp al,[food_y]
    jne food_done
    cmp byte [snake_len],MAX_LEN
    jae food_new
    xor bx,bx
    mov bl,[snake_len]
    mov al,[tail_x]
    mov [snake_x+bx],al
    mov al,[tail_y]
    mov [snake_y+bx],al
    inc byte [snake_len]
    inc word [score]
food_new:
    call generate_food
food_done:
    call draw_game
    mov bp,H_DELAY
    cmp byte [direction],1
    je slower
    cmp byte [direction],3
    jne wait_tick
slower:
    mov bp,V_DELAY
wait_tick:
    mov ah,00h
    int 1Ah
    cmp dx,[last_tick]
    je wait_tick
    mov [last_tick],dx
    dec bp
    jnz wait_tick
    jmp game_loop

game_over:
    mov ax,0003h
    int 10h
    CENTER 10,0Ch,over_text,over_len
    CENTER 12,0Bh,restart_text,restart_len
over_keys:
    xor ah,ah
    int 16h
    cmp al,'r'
    je game_start
    cmp al,'R'
    je game_start
    cmp al,27
    je menu_draw
    jmp over_keys
game_return:
    mov ax,0003h
    int 10h
    jmp menu_draw

init_game:
    mov byte [snake_len],5
    mov byte [direction],0
    mov word [score],0
    mov byte [snake_x],18
    mov byte [snake_y],9
    mov byte [snake_x+1],17
    mov byte [snake_y+1],9
    mov byte [snake_x+2],16
    mov byte [snake_y+2],9
    mov byte [snake_x+3],15
    mov byte [snake_y+3],9
    mov byte [snake_x+4],14
    mov byte [snake_y+4],9
    mov word [seed],0
    call generate_food
    ret

generate_food:
    mov ah,00h
    int 1Ah
    mov ax,dx
    xor ax,[seed]
    inc word [seed]
    xor dx,dx
    mov bx,GRID_W
    div bx
    mov [food_x],dl
    mov ah,00h
    int 1Ah
    mov ax,dx
    xor ax,[seed]
    xor dx,dx
    mov bx,GRID_H
    div bx
    mov [food_y],dl
    xor bx,bx
    mov bl,[snake_len]
    xor si,si
food_overlap:
    cmp si,bx
    jae food_ready
    mov al,[food_x]
    cmp al,[snake_x+si]
    jne food_next
    mov al,[food_y]
    cmp al,[snake_y+si]
    jne food_next
    inc byte [food_x]
    cmp byte [food_x],GRID_W
    jb generate_food
    mov byte [food_x],0
    jmp generate_food
food_next:
    inc si
    jmp food_overlap
food_ready:
    ret

draw_game:
    mov ax,0A000h
    mov es,ax
    xor di,di
    xor ax,ax
    cld
    mov cx,32000
    rep stosw
    ; bright-blue frame, separated from the text header
    mov di,39*320+7
    mov cx,306
    mov al,9
.top: stosb
    loop .top
    mov di,192*320+7
    mov cx,306
.bottom: stosb
    loop .bottom
    mov cx,152
    mov di,40*320+7
.side:
    mov byte [es:di],9
    mov byte [es:di+305],9
    add di,320
    loop .side
    ; Draw a small red strawberry with a green leaf.
    mov al,[food_x]
    xor ah,ah
    mov bx,8
    mul bx
    add ax,8
    mov [base_x],ax
    mov al,[food_y]
    xor ah,ah
    mov bx,8
    mul bx
    add ax,40
    mov [base_y],ax
    call draw_strawberry
    ; blue snake (head bright blue, body cyan)
    xor si,si
    xor cx,cx
    mov cl,[snake_len]
.snake:
    push cx
    mov al,[snake_x+si]
    xor ah,ah
    mov bx,8
    mul bx
    add ax,9
    mov [base_x],ax
    mov al,[snake_y+si]
    xor ah,ah
    mul bx
    add ax,41
    mov [base_y],ax
    mov byte [pixel_color],0Bh
    cmp si,0
    jne .color_set
    mov byte [pixel_color],09h
.color_set:
    call draw_block
    inc si
    pop cx
    loop .snake
    ; Compact text header stays fully above the playfield border.
    mov ah,02h
    xor bh,bh
    mov dh,0
    mov dl,13
    int 10h
    mov si,game_title
    call print_z
    mov ah,02h
    xor bh,bh
    mov dh,1
    mov dl,2
    int 10h
    mov si,score_label
    call print_z
    mov ax,[score]
    call print_number
    mov ah,02h
    xor bh,bh
    mov dh,3
    mov dl,9
    int 10h
    mov si,game_help
    call print_z
    ret

draw_strawberry:
    mov byte [draw_row],0
.straw_row:
    cmp byte [draw_row],8
    jae .done
    mov byte [draw_col],0
.straw_col:
    cmp byte [draw_col],8
    jae .next_row
    xor ax,ax
    mov al,[draw_row]
    mov bl,8
    mul bl
    add al,[draw_col]
    mov si,ax
    mov al,[strawberry_sprite+si]
    test al,al
    jz .skip_pixel
    xor ax,ax
    mov al,[draw_row]
    add ax,[base_y]
    mov bx,320
    mul bx
    mov di,ax
    xor ax,ax
    mov al,[draw_col]
    add ax,[base_x]
    add di,ax
    mov al,[strawberry_sprite+si]
    mov [es:di],al
.skip_pixel:
    inc byte [draw_col]
    jmp .straw_col
.next_row:
    inc byte [draw_row]
    jmp .straw_row
.done:
    ret

draw_block:
    mov di,[base_y]
    mov ax,di
    mov bx,320
    mul bx
    mov di,ax
    add di,[base_x]
    mov al,[pixel_color]
    mov cx,6
.row:
    push cx
    push di
    mov cx,6
    rep stosb
    pop di
    add di,320
    pop cx
    loop .row
    ret

print_z:
    lodsb
    test al,al
    jz .done
    mov ah,0Eh
    mov bx,000Fh
    int 10h
    jmp print_z
.done: ret

print_number:
    mov bx,10
    xor cx,cx
.conv:
    xor dx,dx
    div bx
    push dx
    inc cx
    test ax,ax
    jnz .conv
.out:
    pop dx
    add dl,'0'
    mov al,dl
    mov ah,0Eh
    mov bx,000Fh
    int 10h
    loop .out
    ret

exit_program:
    mov ax,4C00h
    int 21h

selection db 0
score dw 0
seed dw 0
last_tick dw 0
snake_len db 5
snake_x times MAX_LEN db 0
snake_y times MAX_LEN db 0
direction db 0
food_x db 0
food_y db 0
tail_x db 0
tail_y db 0
base_x dw 0
base_y dw 0
pixel_color db 0
draw_row db 0
draw_col db 0
strawberry_sprite db 0,0,0,2,2,0,0,0, 0,0,2,2,2,2,0,0, 0,4,4,12,4,4,4,0, 4,4,4,4,4,4,4,4, 4,4,12,4,4,12,4,4, 0,4,4,4,4,4,4,0, 0,0,4,4,4,4,0,0, 0,0,0,4,4,0,0,0

title db 'PANDORA SNAKE'
title_len equ $-title
subtitle db 'WELCOME TO THE BIOLUMINESCENT WORLD'
subtitle_len equ $-subtitle
menu_title db 'MAIN MENU'
menu_title_len equ $-menu_title
start_text db '[ ENTER ]  START GAME'
start_len equ $-start_text
exit_text db '[ ESC ]    EXIT GAME'
exit_len equ $-exit_text
instructions db 'USE UP/DOWN ARROWS TO SELECT'
instructions_len equ $-instructions
controls db 'ENTER = SELECT     ESC = EXIT'
controls_len equ $-controls
game_title db 'PANDORA SNAKE',0
score_label db 'SCORE: ',0
game_help db 'ARROWS MOVE  ESC: MENU',0
over_text db 'GAME OVER!',0
restart_text db 'PRESS R TO RESTART OR ESC FOR MENU',0
restart_len equ $-restart_text-1
over_len equ 10
