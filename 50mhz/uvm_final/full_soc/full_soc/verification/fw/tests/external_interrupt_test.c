typedef unsigned int uint32_t;

#define DEBUG_OUT_ADDR          0x1000100Cu

#define GPIO_IRQ_ENABLE_ADDR    0x10001010u
#define GPIO_IRQ_STATUS_ADDR    0x10001014u
#define GPIO_IRQ_RISE_ADDR      0x10001018u
#define GPIO_IRQ_FALL_ADDR      0x1000101Cu

#define PLIC_PRIORITY1_ADDR     0x10006000u
#define PLIC_PENDING_ADDR       0x10007000u
#define PLIC_ENABLE_ADDR        0x10008000u
#define PLIC_THRESHOLD_ADDR     0x10009000u

#define DEBUG_OUT       (*(volatile uint32_t *)DEBUG_OUT_ADDR)

#define GPIO_IRQ_ENABLE (*(volatile uint32_t *)GPIO_IRQ_ENABLE_ADDR)
#define GPIO_IRQ_STATUS (*(volatile uint32_t *)GPIO_IRQ_STATUS_ADDR)
#define GPIO_IRQ_RISE   (*(volatile uint32_t *)GPIO_IRQ_RISE_ADDR)
#define GPIO_IRQ_FALL   (*(volatile uint32_t *)GPIO_IRQ_FALL_ADDR)

#define PLIC_PRIORITY1  (*(volatile uint32_t *)PLIC_PRIORITY1_ADDR)
#define PLIC_PENDING    (*(volatile uint32_t *)PLIC_PENDING_ADDR)
#define PLIC_ENABLE     (*(volatile uint32_t *)PLIC_ENABLE_ADDR)
#define PLIC_THRESHOLD  (*(volatile uint32_t *)PLIC_THRESHOLD_ADDR)

#define GPIO_PIN0_MASK        0x00000001u
#define PLIC_GPIO_ENABLE_BIT  0x00000002u

#define TEST_ARMED_VALUE      0xA5A50001u
#define TEST_PASS_VALUE       0x00000001u

volatile uint32_t external_irq_seen;
volatile uint32_t external_irq_mcause;
volatile uint32_t external_irq_claim;

extern void external_irq_trap_entry(void);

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

    DEBUG_OUT = 0u;

    external_irq_seen   = 0u;
    external_irq_mcause = 0u;
    external_irq_claim  = 0u;

    disable_global_interrupts();
    write_mie(0u);

    /*
     * Disable and clear the GPIO interrupt before configuration.
     */
    GPIO_IRQ_ENABLE = 0u;
    GPIO_IRQ_RISE   = 0u;
    GPIO_IRQ_FALL   = 0u;
    GPIO_IRQ_STATUS = GPIO_PIN0_MASK;

    /*
     * Configure PLIC source ID 1, which corresponds to GPIO.
     */
    PLIC_ENABLE    = 0u;
    PLIC_THRESHOLD = 0u;
    PLIC_PRIORITY1 = 3u;
    PLIC_ENABLE    = PLIC_GPIO_ENABLE_BIT;

    write_mtvec((uint32_t)&external_irq_trap_entry);

    /*
     * Configure GPIO pin 0 for rising-edge interrupt detection.
     */
    GPIO_IRQ_RISE   = GPIO_PIN0_MASK;
    GPIO_IRQ_FALL   = 0u;
    GPIO_IRQ_ENABLE = GPIO_PIN0_MASK;

    /*
     * Enable machine external interrupts.
     * mie.MEIE is bit 11.
     */
    write_mie(1u << 11);
    enable_global_interrupts();

    /*
     * Tell the testbench that GPIO pin 0 may now be driven high.
     */
    DEBUG_OUT = TEST_ARMED_VALUE;

    timeout = 50000u;

    while ((external_irq_seen == 0u) && (timeout != 0u))
        timeout--;

    if (timeout == 0u)
        test_fail(0xE1030001u);

    if (external_irq_seen != 1u)
        test_fail(0xE1030002u);

    if (external_irq_mcause != 0x8000000Bu)
        test_fail(0xE1030003u);

    if (external_irq_claim != 1u)
        test_fail(0xE1030004u);

    /*
     * Handler must clear GPIO status and complete PLIC source ID 1.
     */
    if ((GPIO_IRQ_STATUS & GPIO_PIN0_MASK) != 0u)
        test_fail(0xE1030005u);

    if ((PLIC_PENDING & PLIC_GPIO_ENABLE_BIT) != 0u)
        test_fail(0xE1030006u);

    DEBUG_OUT = TEST_PASS_VALUE;

    while (1) {
    }

    return 0;
}
