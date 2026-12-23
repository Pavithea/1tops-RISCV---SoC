typedef unsigned int  uint32_t;
typedef unsigned char uint8_t;

#define DEBUG_OUT_ADDR       0x1000100Cu

#define PLIC_PRIORITY1_ADDR  0x10006000u
#define PLIC_PRIORITY2_ADDR  0x10006004u
#define PLIC_PRIORITY3_ADDR  0x10006008u
#define PLIC_PRIORITY4_ADDR  0x1000600Cu
#define PLIC_PRIORITY5_ADDR  0x10006010u
#define PLIC_PENDING_ADDR    0x10007000u
#define PLIC_ENABLE_ADDR     0x10008000u
#define PLIC_THRESHOLD_ADDR  0x10009000u
#define PLIC_CLAIM_ADDR      0x10009004u

#define DEBUG_OUT       (*(volatile uint32_t *)DEBUG_OUT_ADDR)

#define PLIC_PRIORITY1  (*(volatile uint32_t *)PLIC_PRIORITY1_ADDR)
#define PLIC_PRIORITY2  (*(volatile uint32_t *)PLIC_PRIORITY2_ADDR)
#define PLIC_PRIORITY3  (*(volatile uint32_t *)PLIC_PRIORITY3_ADDR)
#define PLIC_PRIORITY4  (*(volatile uint32_t *)PLIC_PRIORITY4_ADDR)
#define PLIC_PRIORITY5  (*(volatile uint32_t *)PLIC_PRIORITY5_ADDR)
#define PLIC_PENDING    (*(volatile uint32_t *)PLIC_PENDING_ADDR)
#define PLIC_ENABLE     (*(volatile uint32_t *)PLIC_ENABLE_ADDR)
#define PLIC_THRESHOLD  (*(volatile uint32_t *)PLIC_THRESHOLD_ADDR)
#define PLIC_CLAIM      (*(volatile uint32_t *)PLIC_CLAIM_ADDR)

#define SOURCE3_MASK    (1u << 3)
#define SOURCE4_MASK    (1u << 4)
#define SOURCE5_MASK    (1u << 5)
#define ENABLE_MASK     (SOURCE3_MASK | SOURCE4_MASK | SOURCE5_MASK)

static void fail(uint32_t code)
{
    DEBUG_OUT = code;

    while (1) {
        /* Preserve failure code. */
    }
}

static void expect(uint32_t actual, uint32_t expected, uint32_t code)
{
    if (actual != expected)
        fail(code);
}

static uint32_t wait_and_claim(uint32_t expected_id, uint32_t fail_code)
{
    uint32_t claim;
    uint32_t timeout = 200000u;

    do {
        claim = PLIC_CLAIM;

        if (claim == expected_id)
            return claim;

        if (claim != 0u)
            fail(fail_code + 1u);

        timeout--;
    } while (timeout != 0u);

    fail(fail_code);
    return 0u;
}

int main(void)
{
    uint32_t value;

    /*
     * Keep CPU machine interrupts disabled. The test polls CLAIM directly,
     * allowing the PLIC datapath to be checked without entering a trap.
     */
    __asm__ volatile ("csrci mstatus, 8");
    __asm__ volatile ("csrw mie, zero");

    PLIC_ENABLE    = 0u;
    PLIC_THRESHOLD = 0u;

    /*
     * Exercise write branches for all five priority registers.
     * PLIC register accesses must remain word aligned.
     */
    PLIC_PRIORITY1 = 1u;
    PLIC_PRIORITY2 = 2u;

    /*
     * Aligned byte write keeps PADDR at PRIORITY3_OFFSET while producing
     * PSTRB=0001, exercising the false paths for strobe lanes 1, 2 and 3.
     */
    *(volatile uint8_t *)PLIC_PRIORITY3_ADDR = 3u;

    PLIC_PRIORITY4 = 4u;
    PLIC_PRIORITY5 = 5u;

    /*
     * Exercise every implemented read-mux selection.
     */
    expect(PLIC_PRIORITY1, 1u, 0xEA010001u);
    expect(PLIC_PRIORITY2, 2u, 0xEA010002u);
    expect(PLIC_PRIORITY3, 3u, 0xEA010003u);
    expect(PLIC_PRIORITY4, 4u, 0xEA010004u);
    expect(PLIC_PRIORITY5, 5u, 0xEA010005u);

    value = PLIC_PENDING;
    expect(value & ENABLE_MASK, 0u, 0xEA010006u);

    PLIC_ENABLE = ENABLE_MASK;
    expect(PLIC_ENABLE, ENABLE_MASK, 0xEA010007u);

    PLIC_THRESHOLD = 0u;
    expect(PLIC_THRESHOLD, 0u, 0xEA010008u);

    /*
     * No source is pending initially, so CLAIM must return zero.
     */
    expect(PLIC_CLAIM, 0u, 0xEA010009u);

    /*
     * Source 3: UART0.
     * Testbench forces uart0_irq_src after seeing this marker.
     */
    DEBUG_OUT = 0xA3010001u;
    expect(wait_and_claim(3u, 0xEA030000u), 3u, 0xEA030002u);
    expect(PLIC_PENDING & SOURCE3_MASK, 0u, 0xEA030003u);
    PLIC_CLAIM = 3u;
    DEBUG_OUT = 0xA3010002u;

    /*
     * Source 4: UART1.
     */
    DEBUG_OUT = 0xA3010003u;
    expect(wait_and_claim(4u, 0xEA040000u), 4u, 0xEA040002u);
    expect(PLIC_PENDING & SOURCE4_MASK, 0u, 0xEA040003u);
    PLIC_CLAIM = 4u;
    DEBUG_OUT = 0xA3010004u;

    /*
     * Source 5: runtime SPI.
     */
    DEBUG_OUT = 0xA3010005u;
    expect(wait_and_claim(5u, 0xEA050000u), 5u, 0xEA050002u);
    expect(PLIC_PENDING & SOURCE5_MASK, 0u, 0xEA050003u);
    PLIC_CLAIM = 5u;
    DEBUG_OUT = 0xA3010006u;

    /*
     * Threshold equal to priority blocks the interrupt because arbitration
     * requires priority strictly greater than threshold.
     */
    PLIC_THRESHOLD = 5u;
    expect(PLIC_THRESHOLD, 5u, 0xEA060001u);
    expect(PLIC_CLAIM, 0u, 0xEA060002u);

    PLIC_ENABLE    = 0u;
    PLIC_THRESHOLD = 0u;

    DEBUG_OUT = 0x00000001u;

    while (1) {
        /* Successful completion loop. */
    }

    return 0;
}
