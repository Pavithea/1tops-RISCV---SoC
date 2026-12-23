OUTPUT_ARCH(riscv)
ENTRY(_start)

MEMORY
{
    PROG (rx)  : ORIGIN = 0x00010000, LENGTH = 16K
    DATA (rwx) : ORIGIN = 0x00020000, LENGTH = 16K
}

SECTIONS
{
    .text :
    {
        . = ALIGN(4);
        KEEP(*(.text.start))
        *(.text*)
        *(.rodata*)
        . = ALIGN(4);
    } > PROG

    .data :
    {
        . = ALIGN(4);
        _sdata = .;
        *(.data*)
        *(.sdata*)
        . = ALIGN(4);
        _edata = .;
    } > DATA AT > PROG

    _sidata = LOADADDR(.data);

    .bss (NOLOAD) :
    {
        . = ALIGN(4);
        _sbss = .;
        *(.bss*)
        *(.sbss*)
        *(COMMON)
        . = ALIGN(4);
        _ebss = .;
    } > DATA

    _stack_top = ORIGIN(DATA) + LENGTH(DATA) - 16;
}
