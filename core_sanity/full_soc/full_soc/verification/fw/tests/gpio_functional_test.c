typedef unsigned int uint32_t;

#define GPIO_BASE          0x10001000u
#define GPIO_OUT_ADDR      (GPIO_BASE + 0x00u)
#define GPIO_OE_ADDR       (GPIO_BASE + 0x04u)
#define GPIO_IN_ADDR       (GPIO_BASE + 0x08u)
#define DEBUG_OUT_ADDR     (GPIO_BASE + 0x0Cu)
#define GPIO_IRQ_ENABLE    (GPIO_BASE + 0x10u)
#define GPIO_IRQ_STATUS    (GPIO_BASE + 0x14u)
#define GPIO_IRQ_RISE      (GPIO_BASE + 0x18u)
#define GPIO_IRQ_FALL      (GPIO_BASE + 0x1Cu)

#define GPIO_OUT   (*(volatile uint32_t *)GPIO_OUT_ADDR)
#define GPIO_OE    (*(volatile uint32_t *)GPIO_OE_ADDR)
#define GPIO_IN    (*(volatile uint32_t *)GPIO_IN_ADDR)
#define DEBUG_OUT  (*(volatile uint32_t *)DEBUG_OUT_ADDR)

#define IRQ_ENABLE (*(volatile uint32_t *)GPIO_IRQ_ENABLE)
#define IRQ_STATUS (*(volatile uint32_t *)GPIO_IRQ_STATUS)
#define IRQ_RISE   (*(volatile uint32_t *)GPIO_IRQ_RISE)
#define IRQ_FALL   (*(volatile uint32_t *)GPIO_IRQ_FALL)

#define PHASE1_MARKER 0xA5A51001u
#define PHASE2_MARKER 0xA5A51002u

#define PHASE1_OUTPUT 0xA5A55A5Au
#define PHASE1_OE     0xFFFF0000u
#define PHASE1_INPUT  0x13579BDFu

#define PHASE2_OUTPUT 0x5A5AA5A5u
#define PHASE2_OE     0x0000FFFFu
#define PHASE2_INPUT  0x2468ACE0u

static void test_fail(uint32_t code)
{
    DEBUG_OUT = code;

    while (1) {
    }
}

static void wait_for_input(uint32_t expected,
                           uint32_t timeout,
                           uint32_t fail_code)
{
    while (timeout != 0u) {
        if (GPIO_IN == expected)
            return;

        timeout--;
    }

    test_fail(fail_code);
}

int main(void)
{
    DEBUG_OUT = 0u;

    /*
     * Keep GPIO interrupt generation disabled during this functional
     * input/output test.
     */
    IRQ_ENABLE = 0u;
    IRQ_RISE   = 0u;
    IRQ_FALL   = 0u;
    IRQ_STATUS = 0xFFFFFFFFu;

    /*
     * Phase 1: upper 16 pins enabled as outputs.
     */
    GPIO_OUT = PHASE1_OUTPUT;
    GPIO_OE  = PHASE1_OE;

    if (GPIO_OUT != PHASE1_OUTPUT)
        test_fail(0xE4000001u);

    if (GPIO_OE != PHASE1_OE)
        test_fail(0xE4000002u);

    /*
     * Tell the testbench to verify the output buses and apply
     * the first GPIO input pattern.
     */
    DEBUG_OUT = PHASE1_MARKER;

    wait_for_input(PHASE1_INPUT, 50000u, 0xE4000003u);

    /*
     * Phase 2: lower 16 pins enabled as outputs.
     */
    GPIO_OUT = PHASE2_OUTPUT;
    GPIO_OE  = PHASE2_OE;

    if (GPIO_OUT != PHASE2_OUTPUT)
        test_fail(0xE4000004u);

    if (GPIO_OE != PHASE2_OE)
        test_fail(0xE4000005u);

    /*
     * Request the second external GPIO input pattern.
     */
    DEBUG_OUT = PHASE2_MARKER;

    wait_for_input(PHASE2_INPUT, 50000u, 0xE4000006u);

    /*
     * Return all GPIO outputs to the safe disabled state.
     */
    GPIO_OUT = 0u;
    GPIO_OE  = 0u;

    if (GPIO_OUT != 0u)
        test_fail(0xE4000007u);

    if (GPIO_OE != 0u)
        test_fail(0xE4000008u);

    DEBUG_OUT = 0x00000001u;

    while (1) {
    }

    return 0;
}
