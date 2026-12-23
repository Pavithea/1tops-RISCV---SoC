
typedef unsigned int uint32_t;

#define DEBUG_OUT_ADDR 0x1000100Cu
#define DEBUG_OUT (*(volatile uint32_t *)DEBUG_OUT_ADDR)

volatile uint32_t legal_test_mem __attribute__((aligned(4)));
volatile uint32_t legal_ebreak_seen;
volatile uint32_t legal_unexpected_trap;

extern uint32_t rv32i_legal_instruction_test(void);
extern void rv32i_legal_instruction_trap_entry(void);

static void test_fail(uint32_t code)
{
    DEBUG_OUT = 0xE6000000u | code;

    while (1) {
    }
}

int main(void)
{
    uint32_t result;

    legal_test_mem = 0u;
    legal_ebreak_seen = 0u;
    legal_unexpected_trap = 0u;

    __asm__ volatile (
        "csrw mtvec, %0"
        :
        : "r"(rv32i_legal_instruction_trap_entry)
        : "memory"
    );

    result = rv32i_legal_instruction_test();

    if (result != 0u)
        test_fail(result);

    if (legal_ebreak_seen != 1u)
        test_fail(0xE1u);

    if (legal_unexpected_trap != 0u)
        test_fail(0xE2u);

    DEBUG_OUT = 0x00000001u;

    while (1) {
    }

    return 0;
}
