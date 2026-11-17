; This file contains the 64-bit mode entry point.
; The purpose of this file is to set up the environment to call into the rust code.
global start64

extern main

section .text
bits 64
start64:
    ; load 0 into all data segment registers
    mov ax, 0
    mov ss, ax
    mov ds, ax
    mov es, ax
    mov fs, ax
    mov gs, ax

    call main

    ; print `OKAY` to screen
    mov rax, 0x2f592f412f4b2f4f
    mov qword [0xb8000], rax
    hlt
