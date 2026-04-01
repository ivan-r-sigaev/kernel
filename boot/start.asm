; This file contains the kernel entry point.
; The purpose of this file is to enter the 64-bit mode and eventually call the rust code.
global start

extern start64

%define VGA 0xb8000

section .text
bits 32
start:
    mov esp, stack_top

    call check_multiboot
    call check_cpuid
    call check_long_mode

    call set_up_page_tables
    call enable_paging

    ; Set up the long mode Global Descriptor Table.
    lgdt [gdt64.pointer]
    jmp gdt64.code:start64

; Chck if kernel was loaded by Multiboot2 compliant bootloader (EAX should have the magic number).
; https://wiki.osdev.org/Multiboot
check_multiboot:
    cmp eax, 0x36d76289
    jne bad_bootloader
    ret

; Check if CPUID instruction is supported.
; https://wiki.osdev.org/Setting_Up_Long_Mode#Detection_of_CPUID
check_cpuid:
    pushfd
    pop eax
    mov ecx, eax
    xor eax, 1 << 21
    push eax
    popfd
    pushfd
    pop eax
    push ecx
    popfd
    cmp eax, ecx
    je bad_cpu
    ret

; Check if cpu supports long mode.
; https://wiki.osdev.org/Setting_Up_Long_Mode#Checking_for_long_mode_support
check_long_mode:
    mov eax, 0x80000000
    cpuid
    cmp eax, 0x80000001
    jb bad_cpu

    mov eax, 0x80000001
    cpuid
    test edx, 1 << 29
    jz bad_cpu
    ret

; Identity map frist 1GiB of kernel addresses.
set_up_page_tables:
    ; map first P4 entry to P3 table
    mov eax, p3_table
    or eax, 0b11 ; present + writable
    mov [p4_table], eax

    ; map first P3 entry to P2 table
    mov eax, p2_table
    or eax, 0b11 ; present + writable
    mov [p3_table], eax

    ; map each P2 entry to a huge 2MiB page
    mov ecx, 0         ; counter variable

.map_p2_table:
    ; map ecx-th P2 entry to a huge page that starts at address 2MiB*ecx
    mov eax, 0x200000  ; 2MiB
    mul ecx            ; start address of ecx-th page
    or eax, 0b10000011 ; present + writable + huge
    mov [p2_table + ecx * 8], eax ; map ecx-th entry

    inc ecx            ; increase counter
    cmp ecx, 512       ; if counter == 512, the whole P2 table is mapped
    jne .map_p2_table  ; else map the next entry

    ret

; Enables paging.
enable_paging:
    ; load P4 to cr3 register (cpu uses this to access the P4 table)
    mov eax, p4_table
    mov cr3, eax

    ; enable PAE-flag in cr4 (Physical Address Extension)
    mov eax, cr4
    or eax, 1 << 5
    mov cr4, eax

    ; set the long mode bit in the EFER MSR (model specific register)
    mov ecx, 0xC0000080
    rdmsr
    or eax, 1 << 8
    wrmsr

    ; enable paging in the cr0 register
    mov eax, cr0
    or eax, 1 << 31
    mov cr0, eax

    ret

; Prinits "UNSUPPORTED BOOTLOADER" in red and halts.
bad_bootloader:
    mov dword [VGA + 0], 0x044e0455
    mov dword [VGA + 4], 0x04550453
    mov dword [VGA + 8], 0x04500450
    mov dword [VGA + 12], 0x0452044f
    mov dword [VGA + 16], 0x04450454
    mov dword [VGA + 20], 0x04200444
    mov dword [VGA + 24], 0x044f0442
    mov dword [VGA + 28], 0x0454044f
    mov dword [VGA + 32], 0x044f044c
    mov dword [VGA + 36], 0x04440441
    mov dword [VGA + 40], 0x04520445
    hlt

; Prinits "UNSUPPORTED CPU" in red and halts.
bad_cpu:
    mov dword [VGA + 0], 0x044e0455
    mov dword [VGA + 4], 0x04550453
    mov dword [VGA + 8], 0x04500450
    mov dword [VGA + 12], 0x0452044f
    mov dword [VGA + 16], 0x04450454
    mov dword [VGA + 20], 0x04200444
    mov dword [VGA + 24], 0x04500443
    mov word [VGA + 28], 0x0455
    hlt

section .bss
align 4096
p4_table:
    resb 4096
p3_table:
    resb 4096
p2_table:
    resb 4096
stack_bottom:
    resb 64
stack_top:

section .rodata
gdt64:
    dq 0 ; zero entry
.code: equ $ - gdt64 ; new
    dq (1<<43) | (1<<44) | (1<<47) | (1<<53) ; code segment
.pointer:
    dw $ - gdt64 - 1
    dq gdt64
