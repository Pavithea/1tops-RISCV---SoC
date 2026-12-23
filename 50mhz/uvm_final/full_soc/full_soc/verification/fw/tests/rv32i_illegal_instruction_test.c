
typedef unsigned int uint32_t;

#define DEBUG_OUT_ADDR 0x1000100Cu
#define DEBUG_OUT (*(volatile uint32_t *)DEBUG_OUT_ADDR)

#define EXPECTED_ILLEGAL_TRAPS 21u

volatile uint32_t illegal_trap_count;
volatile uint32_t illegal_bad_cause;
volatile uint32_t illegal_bad_mtval;
volatile uint32_t illegal_last_mepc;

extern void rv32i_illegal_instruction_sequence(void);
extern void rv32i_illegal_instruction_trap_entry(void);

static void test_fail(uint32_t code)
{
    DEBUG_OUT = code;

    while (1) {
    }
}

int main(void)
{
    illegal_trap_count = 0u;
    illegal_bad_cause = 0u;
    illegal_bad_mtval = 0u;
    illegal_last_mepc = 0u;

    __asm__ volatile (
        "csrw mtvec, %0"
        :
        : "r"(rv32i_illegal_instruction_trap_entry)
        : "memory"
    );

    rv32i_illegal_instruction_sequence();

    if (illegal_trap_count != EXPECTED_ILLEGAL_TRAPS)
        test_fail(0xE7000000u | illegal_trap_count);

    if (illegal_bad_cause != 0u)
        test_fail(0xE7010001u);

    if (illegal_bad_mtval != 0u)
        test_fail(0xE7020001u);

    if (illegal_last_mepc == 0u)
        test_fail(0xE7030001u);

    DEBUG_OUT = 0x00000001u;

    while (1) {
    }

    return 0;
}
