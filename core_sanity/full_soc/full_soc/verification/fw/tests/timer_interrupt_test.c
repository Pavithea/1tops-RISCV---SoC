typedef unsigned int uint32_t;

#define DEBUG_OUT_ADDR      0x1000100Cu
#define CLINT_MTIMECMP_LO   0x10005008u
#define CLINT_MTIMECMP_HI   0x1000500Cu
#define CLINT_MTIME_LO      0x10005010u
#define CLINT_MTIME_HI      0x10005014u

#define DEBUG_OUT    (*(volatile uint32_t *)DEBUG_OUT_ADDR)
#define MTIMECMP_LO  (*(volatile uint32_t *)CLINT_MTIMECMP_LO)
#define MTIMECMP_HI  (*(volatile uint32_t *)CLINT_MTIMECMP_HI)
#define MTIME_LO     (*(volatile uint32_t *)CLINT_MTIME_LO)
#define MTIME_HI     (*(volatile uint32_t *)CLINT_MTIME_HI)

volatile uint32_t timer_irq_seen;
volatile uint32_t timer_irq_mcause;

extern void timer_irq_trap_entry(void);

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

static inline void enable_global_interrupts(void)
{
    uint32_t mask = 1u << 3; /* mstatus.MIE */

    __asm__ volatile ("csrs mstatus, %0" :: "r"(mask));
}

int main(void)
{
    uint32_t current_time;
    uint32_t compare_time;
    uint32_t timeout;

    timer_irq_seen   = 0u;
    timer_irq_mcause = 0u;

    /*
     * Disable the timer source while configuring MTIMECMP.
     */
    MTIMECMP_HI = 0xFFFFFFFFu;
    MTIMECMP_LO = 0xFFFFFFFFu;

    write_mtvec((uint32_t)&timer_irq_trap_entry);

    /* Enable only machine timer interrupts: mie.MTIE = bit 7. */
    write_mie(1u << 7);

    /*
     * MTIME is still far below 32-bit overflow in this simulation.
     * Schedule the interrupt 200 timer clocks in the future.
     */
    current_time = MTIME_LO;
    compare_time = current_time + 200u;

    /*
     * Safe RV32 MTIMECMP programming sequence:
     * keep high word large, write low target, then commit high word.
     */
    MTIMECMP_HI = 0xFFFFFFFFu;
    MTIMECMP_LO = compare_time;
    MTIMECMP_HI = 0u;

    enable_global_interrupts();

    timeout = 20000u;

    while ((timer_irq_seen == 0u) && (timeout != 0u))
        timeout--;

    if (timeout == 0u)
        test_fail(0xE1020001u);

    if (timer_irq_seen != 1u)
        test_fail(0xE1020002u);

    if (timer_irq_mcause != 0x80000007u)
        test_fail(0xE1020003u);

    /*
     * The handler moves MTIMECMP into the far future,
     * so the timer source must be deasserted.
     */
    if ((MTIMECMP_LO != 0xFFFFFFFFu) ||
        (MTIMECMP_HI != 0xFFFFFFFFu))
        test_fail(0xE1020004u);

    DEBUG_OUT = 0x00000001u;

    while (1) {
    }

    return 0;
}
