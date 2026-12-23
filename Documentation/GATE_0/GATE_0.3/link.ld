OUTPUT_ARCH("riscv")
ENTRY(_start)

SECTIONS
{
  . = 0x80000000;
  .text : {
    *(.text.init)
    *(.text .text.*)
  }
  .rodata : { *(.rodata .rodata.*) }
  . = ALIGN(0x1000);
  .tohost : { *(.tohost) }
  .data : { *(.data .data.*) }
  .bss  : { *(.bss .bss.*) }
  . = ALIGN(16);
  . += 0x1000;
  _stack_top = .;
}
