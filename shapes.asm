; ==============================================================================
; Shape Generation System
; ==============================================================================
; Description: This program generates different shapes using '*' characters
;              in the terminal. It demonstrates decoupled design with separate
;              functions for each shape type.
; ==============================================================================

section .data
    ; ========================================================================
    ; CONSTANTS AND MESSAGES
    ; ========================================================================

    ; Menu prompt message
    msg_menu    db "Shape Generator. Enter Choice (1: Line, 2: Rect, 3: Circle, 4: Triangle, 5: Square, 6: Exit): ", 0

    ; Error and status messages
    msg_err_in  db "Error: Invalid choice! Please enter a number between 1-6.", 0xA, 0
    msg_success db "Shape rendered successfully.", 0xA, 0

    ; Character definitions
    newline     db 0xA, 0   ; Linux line feed (LF) for newline
    star        db '*'      ; Character used for drawing shapes
    space       db ' '      ; Space character for hollow interiors

    ; Buffer for user input
    input_buf   times 4 db 0

    ; Shape size parameter (controls the size of all shapes)
    size_param  dd 6      ; Default size for all shapes

section .bss
    ; ========================================================================
    ; UNINITIALIZED DATA
    ; ========================================================================
    choice      resd 1      ; Stores user's menu choice (1-6)

section .text
    global _start

; ============================================================================
; MAIN PROGRAM ENTRY POINT
; ============================================================================
_start:
    ; ------------------------------------------------------------------------
    ; Display the menu to the user
    ; ------------------------------------------------------------------------
    push msg_menu
    call print_string
    add esp, 4              ; Clean up stack after function call

    ; ------------------------------------------------------------------------
    ; Get user input from keyboard
    ; ------------------------------------------------------------------------
    mov eax, 3              ; sys_read system call
    mov ebx, 0              ; File descriptor: stdin (0)
    mov ecx, input_buf      ; Buffer to store input
    mov edx, 2              ; Read 2 bytes (digit + newline)
    int 0x80                ; Call kernel

    ; ------------------------------------------------------------------------
    ; Convert ASCII character to integer
    ; ------------------------------------------------------------------------
    movzx eax, byte [input_buf] ; Get first character (ASCII digit)
    sub eax, '0'            ; Convert from ASCII to integer (e.g., '1' -> 1)
    mov [choice], eax       ; Store the integer choice

    ; ------------------------------------------------------------------------
    ; Decoupled dispatch routing - branch to appropriate shape function
    ; ------------------------------------------------------------------------
    mov eax, [choice]       ; Load user's choice

    cmp eax, 1
    je draw_line            ; Choice 1: Draw a line

    cmp eax, 2
    je draw_rect            ; Choice 2: Draw a rectangle

    cmp eax, 3
    je draw_circle          ; Choice 3: Draw a circle

    cmp eax, 4
    je draw_triangle        ; Choice 4: Draw a triangle

    cmp eax, 5
    je draw_square          ; Choice 5: Draw a square

    cmp eax, 6
    je exit_program         ; Choice 6: Exit the program

    ; ------------------------------------------------------------------------
    ; Invalid input handling
    ; ------------------------------------------------------------------------
    push msg_err_in
    call print_string
    add esp, 4
    jmp exit_program

; ============================================================================
; DRAW LINE
; ============================================================================
; Description: Draws a horizontal line of '*' characters
; Parameters: Uses size_param for line length
; ============================================================================
draw_line:
    push ebp                ; Save base pointer
    mov ebp, esp            ; Set up stack frame
    pusha                   ; Save all general-purpose registers

    mov ecx, [size_param]   ; Set loop counter to line length

.line_loop:
    ; Print a single star character
    mov eax, [star]         ; Load the star character value
    push eax                ; Pass character value to print function
    call print_char         ; Print the character
    add esp, 4              ; Clean up stack
    loop .line_loop         ; Decrement ECX and loop if not zero

    ; Print newline after the line
    push newline
    call print_string
    add esp, 4

    popa                    ; Restore all registers
    mov esp, ebp            ; Restore stack pointer
    pop ebp                 ; Restore base pointer
    jmp success_end         ; Jump to success handler

; ============================================================================
; DRAW RECTANGLE
; ============================================================================
; Description: Draws a hollow rectangle using '*' for borders
; Algorithm: Prints stars on edges, spaces in the interior
; Parameters: Uses size_param for both width and height
; ============================================================================
draw_rect:
    push ebp
    mov ebp, esp
    pusha

    mov ebx, [size_param]   ; Height of rectangle
    mov esi, [size_param]
    imul esi, 3             ; Width = Height * 3

.rect_row:
    push ebx                ; Save current row counter
    mov ecx, esi            ; Width counter for current row

.rect_col:
    ; Check if current position is on the border
    cmp ecx, esi            ; Right edge?
    je .rect_star
    cmp ecx, 1              ; Left edge?
    je .rect_star
    cmp ebx, [size_param]   ; Top edge?
    je .rect_star
    cmp ebx, 1              ; Bottom edge?
    je .rect_star

    ; Interior - print space
    mov eax, [space]
    push eax
    call print_char
    add esp, 4
    jmp .rect_continue

.rect_star:
    ; Border - print star
    mov eax, [star]
    push eax
    call print_char
    add esp, 4

.rect_continue:
    dec ecx                 ; Decrement column counter
    cmp ecx, 0
    jg .rect_col            ; Continue if more columns remain

    ; End of row - print newline
    push newline
    call print_string
    add esp, 4

    pop ebx                 ; Restore row counter
    dec ebx                 ; Move to next row
    cmp ebx, 0
    jg .rect_row            ; Continue if more rows remain

    popa
    mov esp, ebp
    pop ebp
    jmp success_end

; ============================================================================
; DRAW CIRCLE
; ============================================================================
; Description: Draws a hollow circle using the midpoint circle algorithm
; Algorithm: Checks if point is within tolerance of radius using x² + y² = r²
; Parameters: Uses size_param as radius
; ============================================================================
draw_circle:
    push ebp
    mov ebp, esp
    pusha

    mov ebx, [size_param]   ; Radius of the circle
    mov ecx, 0              ; Row counter (y-coordinate)
    mov edi, ebx
    imul edi, 2             ; Diameter = 2 * radius

.circ_row:
    ; Check if we've processed all rows
    cmp ecx, edi
    jg .circ_done

    mov edx, 0              ; Column counter (x-coordinate)

.circ_col:
    ; Check if we've processed all columns
    cmp edx, edi
    jg .circ_next_row

    ; Calculate distance from center (center = radius)
    ; Formula: distance = sqrt((x - cx)² + (y - cy)²)
    ; We compare distance² with radius²
    mov eax, edx
    sub eax, ebx            ; x = col - radius
    imul eax, eax           ; x²

    mov esi, ecx
    sub esi, ebx            ; y = row - radius
    imul esi, esi           ; y²

    add eax, esi            ; distance² = x² + y²
    mov esi, ebx
    imul esi, esi           ; radius²

    ; Check if point is on the circle (within tolerance)
    ; Hollow circle: print star if distance² is close to radius²
    sub eax, esi            ; distance² - radius²
    cmp eax, 0
    jl .circ_neg            ; If negative, take absolute value
    cmp eax, ebx            ; Check if within tolerance (radius)
    jle .circ_star
    jmp .circ_space

.circ_neg:
    neg eax                 ; Absolute value
    cmp eax, ebx            ; Check if within tolerance (radius)
    jle .circ_star
    jmp .circ_space

.circ_star:
    ; Point is on circle - print star
    mov eax, [star]
    push eax
    call print_char
    add esp, 4
    jmp .circ_continue

.circ_space:
    ; Point is inside or outside - print space
    mov eax, [space]
    push eax
    call print_char
    add esp, 4

.circ_continue:
    inc edx                 ; Move to next column
    jmp .circ_col

.circ_next_row:
    ; End of row - print newline
    push newline
    call print_string
    add esp, 4
    inc ecx                 ; Move to next row
    jmp .circ_row

.circ_done:
    popa
    mov esp, ebp
    pop ebp
    jmp success_end

; ============================================================================
; DRAW TRIANGLE
; ============================================================================
; Description: Draws a hollow equilateral triangle
; Algorithm: Prints stars on left edge, right edge, and base; spaces inside
; Parameters: Uses size_param for triangle height
; ============================================================================
draw_triangle:
    push ebp
    mov ebp, esp
    pusha

    mov ebx, [size_param]   ; Height of triangle
    mov ecx, 1              ; Row counter (starting from top)

.tri_row:
    ; Check if we've processed all rows
    cmp ecx, ebx
    jg .tri_done

    ; Print leading spaces for centering
    mov edx, ebx
    sub edx, ecx            ; Number of leading spaces = size - row

.tri_spaces:
    cmp edx, 0
    jle .tri_print_stars    ; If no more spaces, start printing stars
    mov eax, [space]
    push eax
    call print_char
    add esp, 4
    dec edx
    jmp .tri_spaces

.tri_print_stars:
    ; Calculate width of current row: width = 2*row - 1
    mov edx, ecx
    imul edx, 2
    dec edx                 ; width = 2*row - 1

    mov esi, 1              ; Position counter in current row

.tri_stars_loop:
    ; Check if we've processed all positions in this row
    cmp esi, edx
    jg .tri_next_row

    ; Hollow triangle logic: print stars only on edges
    cmp ecx, ebx            ; Base row (last row)?
    je .tri_star_full       ; If base row, print all stars

    cmp esi, 1              ; Left edge?
    je .tri_star
    cmp esi, edx            ; Right edge?
    je .tri_star

    ; Interior - print space
    mov eax, [space]
    push eax
    call print_char
    add esp, 4
    jmp .tri_continue

.tri_star_full:
    ; Base row - print star for every position
    mov eax, [star]
    push eax
    call print_char
    add esp, 4
    jmp .tri_continue

.tri_star:
    ; Edge - print star
    mov eax, [star]
    push eax
    call print_char
    add esp, 4

.tri_continue:
    inc esi                 ; Move to next position
    jmp .tri_stars_loop

.tri_next_row:
    ; End of row - print newline
    push newline
    call print_string
    add esp, 4
    inc ecx                 ; Move to next row
    jmp .tri_row

.tri_done:
    popa
    mov esp, ebp
    pop ebp
    jmp success_end

; ============================================================================
; DRAW SQUARE
; ============================================================================
; Description: Draws a hollow square using '*' for borders
; Algorithm: Similar to rectangle but with equal width and height
; Parameters: Uses size_param for both width and height
; ============================================================================
draw_square:
    push ebp
    mov ebp, esp
    pusha

    mov ebx, [size_param]   ; Height of square
    mov esi, [size_param]   ; Width of square
    imul esi, 2

.square_row:
    push ebx                ; Save current row counter
    mov ecx, esi            ; Width counter for current row

.square_col:
    ; Check if current position is on the border
    cmp ecx, esi            ; Right edge?
    je .square_star
    cmp ecx, 1              ; Left edge?
    je .square_star
    cmp ebx, [size_param]   ; Top edge?
    je .square_star
    cmp ebx, 1              ; Bottom edge?
    je .square_star

    ; Interior - print space
    mov eax, [space]
    push eax
    call print_char
    add esp, 4
    jmp .square_continue

.square_star:
    ; Border - print star
    mov eax, [star]
    push eax
    call print_char
    add esp, 4

.square_continue:
    dec ecx                 ; Decrement column counter
    cmp ecx, 0
    jg .square_col          ; Continue if more columns remain

    ; End of row - print newline
    push newline
    call print_string
    add esp, 4

    pop ebx                 ; Restore row counter
    dec ebx                 ; Move to next row
    cmp ebx, 0
    jg .square_row          ; Continue if more rows remain

    popa
    mov esp, ebp
    pop ebp
    jmp success_end

; ============================================================================
; SUCCESS HANDLER
; ============================================================================
; Description: Prints success message after shape is drawn
; ============================================================================
success_end:
    push msg_success
    call print_string
    add esp, 4
    jmp exit_program

; ============================================================================
; EXIT PROGRAM
; ============================================================================
; Description: Cleanly exits the program with return code 0
; ============================================================================
exit_program:
    mov eax, 1              ; sys_exit system call
    xor ebx, ebx            ; Return code 0 (success)
    int 0x80                ; Call kernel to exit

; ============================================================================
; HELPER FUNCTIONS
; ============================================================================

; ----------------------------------------------------------------------------
; print_string - Prints a null-terminated string
; ----------------------------------------------------------------------------
; Input:  [EBP+8] - Pointer to the string to print
; Output: None
; Registers preserved: All
; ----------------------------------------------------------------------------
print_string:
    push ebp
    mov ebp, esp
    pusha                   ; Save all registers

    mov ecx, [ebp + 8]      ; Get string pointer
    mov edx, 0              ; Initialize length counter

.find_len:
    ; Calculate string length by finding null terminator
    cmp byte [ecx + edx], 0 ; Check if current byte is null
    je .got_len             ; If found, we have the length
    inc edx                 ; Increment length counter
    jmp .find_len           ; Continue searching

.got_len:
    cmp edx, 0              ; Check if string is empty
    je .done                ; If empty, skip printing

    ; Print the string using sys_write
    mov eax, 4              ; sys_write system call
    mov ebx, 1              ; File descriptor: stdout (1)
    int 0x80                ; Call kernel

.done:
    popa                    ; Restore all registers
    mov esp, ebp
    pop ebp
    ret

; ----------------------------------------------------------------------------
; print_char - Prints a single character
; ----------------------------------------------------------------------------
; Input:  [EBP+8] - Character value to print (as integer)
; Output: None
; Registers preserved: All
; ----------------------------------------------------------------------------
print_char:
    push ebp
    mov ebp, esp
    pusha                   ; Save all registers

    ; Create a null-terminated string with the character
    sub esp, 4              ; Allocate space on stack
    mov eax, [ebp + 8]      ; Get character value from parameter
    mov [esp], al           ; Store character at the allocated space
    mov byte [esp + 1], 0   ; Add null terminator

    ; Print the character using sys_write
    mov eax, 4              ; sys_write system call
    mov ebx, 1              ; File descriptor: stdout (1)
    mov ecx, esp            ; Pointer to character (on stack)
    mov edx, 1              ; Length = 1 character
    int 0x80                ; Call kernel

    add esp, 4              ; Clean up allocated stack space
    popa                    ; Restore all registers
    mov esp, ebp
    pop ebp
    ret
