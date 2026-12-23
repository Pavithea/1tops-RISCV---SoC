typedef unsigned int uint32_t;

#define DEBUG_OUT_ADDR       0x1000100Cu

#define TIMER_BASE           0x10000000u
#define TIMER_CTRL_ADDR      (TIMER_BASE + 0x00u)
#define TIMER_COUNT_ADDR     (TIMER_BASE + 0x04u)
#define TIMER_COMPARE_ADDR   (TIMER_BASE + 0x08u)
#define TIMER_STATUS_ADDR    (TIMER_BASE + 0x0Cu)

#define PLIC_PRIORITY2_ADDR  0x10006004u
#define PLIC_PENDING_ADDR    0x10007000u
#define PLIC_ENABLE_ADDR     0x10008000u
#define PLIC_THRESHOLD_ADDR  0x10009000u

#define DEBUG_OUT      (*(volatile uint32_t *)DEBUG_OUT_ADDR)

#define TIMER_CTRL     (*(volatile uint32_t *)TIMER_CTRL_ADDR)
#define TIMER_COUNT    (*(volatile uint32_t *)TIMER_COUNT_ADDR)
#define TIMER_COMPARE  (*(volatile uint32_t *)TIMER_COMPARE_ADDR)
#define TIMER_STATUS   (*(volatile uint32_t *)TIMER_STATUS_ADDR)

#define PLIC_PRIORITY2 (*(volatile uint32_t *)PLIC_PRIORITY2_ADDR)
#define PLIC_PENDING   (*(volatile uint32_t *)PLIC_PENDING_ADDR)
#define PLIC_ENABLE    (*(volatile uint32_t *)PLIC_ENABLE_ADDR)
#define PLIC_THRESHOLD (*(volatile uint32_t *)PLIC_THRESHOLD_ADDR)

#define TIMER_ENABLE       0x00000001u
#define TIMER_IRQ_ENABLE   0x00000002u
#define TIMER_STATUS_BIT   0x00000001u
#define PLIC_TIMER_BIT     0x00000004u

volatile uint32_t general_timer_irq_seen;
volatile uint32_t general_timer_irq_mcause;
volatile uint32_t general_timer_irq_claim;

extern void general_timer_trap_entry(void);

static void test_fail(uint32_t code)
{
    DEBUG_OUT = code;

    while (1) {
    }
}

static inline void write_mtvec(uint32_t value)
{
    __asm__ volatile ("csrw mtvec, %0" :: "r"(value));
}

static inline void write_mie(uint32_t value)
{
    __asm__ volatile ("csrw mie, %0" :: "r"(value));
}

static inline void disable_global_interrupts(void)
{
    uint32_t mask = 1u << 3;

    __asm__ volatile ("csrc mstatus, %0" :: "r"(mask));
}

static inline void enable_global_interrupts(void)
{
    uint32_t mask = 1u << 3;

    __asm__ volatile ("csrs mstatus, %0" :: "r"(mask));
}

int main(void)
{
    uint32_t timeout;
    uint32_t count_before;
    uint32_t count_after;

    DEBUG_OUT = 0u;

    general_timer_irq_seen   = 0u;
    general_timer_irq_mcause = 0u;
    general_timer_irq_claim  = 0u;

    disable_global_interrupts();
    write_mie(0u);

    /*
     * Start from a disabled and cleared timer state.
     */
    TIMER_CTRL   = 0u;
    TIMER_STATUS = TIMER_STATUS_BIT;

    /*
     * Verify writable COUNT and COMPARE registers while disabled.
     */
    TIMER_COUNT = 0x00001234u;

    if (TIMER_COUNT != 0x00001234u)
        test_fail(0xE5000001u);

    TIMER_COMPARE = 32u;

    if (TIMER_COMPARE != 32u)
        test_fail(0xE5000002u);

    /*
     * Enable counting without IRQ delivery and wait for expiration.
     */
    TIMER_COUNT = 0u;
    TIMER_CTRL  = TIMER_ENABLE;

    timeout = 10000u;

    while (((TIMER_STATUS & TIMER_STATUS_BIT) == 0u) &&
           (timeout != 0u)) {
        timeout--;
    }

    if (timeout == 0u)
        test_fail(0xE5000003u);

    /*
     * Disable the timer and verify sticky status clearing.
     */
    TIMER_CTRL   = 0u;
    TIMER_STATUS = TIMER_STATUS_BIT;

    if ((TIMER_STATUS & TIMER_STATUS_BIT) != 0u)
        test_fail(0xE5000004u);

    /*
     * COMPARE=0 must disable expiration while counting continues.
     */
    TIMER_COMPARE = 0u;
    TIMER_COUNT   = 0u;
    TIMER_CTRL    = TIMER_ENABLE;

    count_before = TIMER_COUNT;

    for (timeout = 0u; timeout < 64u; timeout++)
        count_after = TIMER_COUNT;

    if ((TIMER_STATUS & TIMER_STATUS_BIT) != 0u)
        test_fail(0xE5000005u);

    if (count_after == count_before)
        test_fail(0xE5000006u);

    TIMER_CTRL = 0u;

    /*
     * Configure PLIC source ID 2 for the general-purpose timer.
     */
    PLIC_ENABLE    = 0u;
    PLIC_THRESHOLD = 0u;
    PLIC_PRIORITY2 = 3u;
    PLIC_ENABLE    = PLIC_TIMER_BIT;

    write_mtvec((uint32_t)&general_timer_trap_entry);

    /*
     * Enable machine external interrupts: mie.MEIE is bit 11.
     */
    write_mie(1u << 11);

    TIMER_STATUS  = TIMER_STATUS_BIT;
    TIMER_COMPARE = 64u;
    TIMER_COUNT   = 0u;

    enable_global_interrupts();

    /*
     * Enable timer counting and timer IRQ generation.
     */
    TIMER_CTRL = TIMER_ENABLE | TIMER_IRQ_ENABLE;

    timeout = 50000u;

    while ((general_timer_irq_seen == 0u) &&
           (timeout != 0u)) {
        timeout--;
    }

    if (timeout == 0u)
        test_fail(0xE5010001u);

    if (general_timer_irq_seen != 1u)
        test_fail(0xE5010002u);

    if (general_timer_irq_mcause != 0x8000000Bu)
        test_fail(0xE5010003u);

    if (general_timer_irq_claim != 2u)
        test_fail(0xE5010004u);

    if ((TIMER_STATUS & TIMER_STATUS_BIT) != 0u)
        test_fail(0xE5010005u);

    if ((PLIC_PENDING & PLIC_TIMER_BIT) != 0u)
        test_fail(0xE5010006u);

    if (TIMER_CTRL != 0u)
        test_fail(0xE5010007u);

    DEBUG_OUT = 0x00000001u;

    while (1) {
    }

    return 0;
}
