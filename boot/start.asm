; This file contains the kernel entry point.
; The purpose of this file is to initialize the environment to be able to call into the rust code.
global start

section .text
bits 32
start:
    ; print `OK` to screen
    mov dword [0xb8000], 0x2f4b2f4f
    hlt
