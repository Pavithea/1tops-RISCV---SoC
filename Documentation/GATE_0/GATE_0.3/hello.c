#include <stdint.h>

extern volatile uint32_t tohost[2];
extern volatile uint32_t fromhost[2];

static volatile uint64_t magic_mem[8] __attribute__((aligned(64)));

static void bare_print(const char *str, uint32_t len) {
    magic_mem[0] = 64;                       /* HTIF SYS_write        */
    magic_mem[1] = 1;                        /* fd = 1 (stdout)       */
    magic_mem[2] = (uint64_t)(uintptr_t)str; /* string address        */
    magic_mem[3] = len;                      /* byte length           */

    asm volatile("" ::: "memory");
    tohost[0] = (uint32_t)(uintptr_t)magic_mem;

    while (fromhost[0] == 0 && fromhost[1] == 0) {
        /* wait for Spike host to print */
    }
    fromhost[0] = 0;
    fromhost[1] = 0;
}

int main(void) {
    static const char msg[] = "Hello, RISC-V World!\n";
    bare_print(msg, sizeof(msg) - 1);
    return 0;
}
