typedef unsigned int uint32_t;

#define DEBUG_OUT_ADDR  0x1000100Cu
#define CLINT_MSIP_ADDR 0x10005000u

#define DEBUG_OUT  (*(volatile uint32_t *)DEBUG_OUT_ADDR)
#define CLINT_MSIP (*(volatile uint32_t *)CLINT_MSIP_ADDR)

volatile uint32_t software_irq_seen;
volatile uint32_t software_irq_mcause;

extern void software_irq_trap_entry(void);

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
    uint32_t timeout;

    software_irq_seen   = 0u;
    software_irq_mcause = 0u;
    CLINT_MSIP          = 0u;

    /* Direct-mode machine trap entry address. */
    write_mtvec((uint32_t)&software_irq_trap_entry);

    /* Enable only the machine software interrupt: mie.MSIE = bit 3. */
    write_mie(1u << 3);

    /* Enable machine interrupts globally: mstatus.MIE = bit 3. */
    enable_global_interrupts();

    /* Generate the CLINT machine software interrupt. */
    CLINT_MSIP = 1u;

    timeout = 10000u;

    while ((software_irq_seen == 0u) && (timeout != 0u))
        timeout--;

    if (timeout == 0u)
        test_fail(0xE1010001u);

    if (software_irq_seen != 1u)
        test_fail(0xE1010002u);

    if (software_irq_mcause != 0x80000003u)
        test_fail(0xE1010003u);

    if ((CLINT_MSIP & 1u) != 0u)
        test_fail(0xE1010004u);

    DEBUG_OUT = 0x00000001u;

    while (1) {
    }

    return 0;
}
