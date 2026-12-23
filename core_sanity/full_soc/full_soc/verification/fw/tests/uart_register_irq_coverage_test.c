typedef unsigned int uint32_t;

#define DEBUG_OUT_ADDR    0x1000100Cu
#define UART0_BASE        0x10003000u
#define UART1_BASE        0x10004000u

#define UART_RBR_THR_DLL  0x00u
#define UART_IER_DLM      0x04u
#define UART_IIR_FCR      0x08u
#define UART_LCR          0x0Cu
#define UART_MCR          0x10u
#define UART_LSR          0x14u
#define UART_MSR          0x18u
#define UART_SCR          0x1Cu

#define LSR_DR            0x01u
#define LSR_OE            0x02u

#define IIR_MODEM         0x00u
#define IIR_THRE          0x02u
#define IIR_RDA           0x04u
#define IIR_RLS           0x06u
#define IIR_MASK          0x0Fu

#define DEBUG_OUT (*(volatile uint32_t *)DEBUG_OUT_ADDR)

static void uart_write(uint32_t base, uint32_t offset, uint32_t value)
{
    *(volatile uint32_t *)(base + offset) = value;
}

static uint32_t uart_read(uint32_t base, uint32_t offset)
{
    return *(volatile uint32_t *)(base + offset);
}

static void delay_cycles(uint32_t count)
{
    while (count != 0u) {
        __asm__ volatile ("nop");
        count--;
    }
}

static void fail(uint32_t code)
{
    DEBUG_OUT = code;

    while (1) {
    }
}

static uint32_t wait_iir(
    uint32_t base,
    uint32_t expected,
    uint32_t timeout
)
{
    while (timeout != 0u) {
        if ((uart_read(base, UART_IIR_FCR) & IIR_MASK) == expected)
            return 1u;

        timeout--;
    }

    return 0u;
}

static uint32_t wait_lsr(
    uint32_t base,
    uint32_t mask,
    uint32_t timeout
)
{
    while (timeout != 0u) {
        if ((uart_read(base, UART_LSR) & mask) == mask)
            return 1u;

        timeout--;
    }

    return 0u;
}

static void configure_uart(uint32_t base, uint32_t fail_base)
{
    uint32_t value;

    /* Disable interrupts. */
    uart_write(base, UART_IER_DLM, 0u);

    /* Exercise DLL and DLM write/read paths with DLAB set. */
    uart_write(base, UART_LCR, 0x83u);
    uart_write(base, UART_RBR_THR_DLL, 0x01u);
    uart_write(base, UART_IER_DLM, 0x00u);

    value = uart_read(base, UART_RBR_THR_DLL) & 0xFFu;
    if (value != 0x01u)
        fail(fail_base | 0x01u);

    value = uart_read(base, UART_IER_DLM) & 0xFFu;
    if (value != 0x00u)
        fail(fail_base | 0x02u);

    /* Return to DLAB=0, 8N1. */
    uart_write(base, UART_LCR, 0x03u);

    /* Exercise every FIFO trigger-selection branch: 1, 4, 8 and 14. */
    uart_write(base, UART_IIR_FCR, 0x07u);
    uart_write(base, UART_IIR_FCR, 0x47u);
    uart_write(base, UART_IIR_FCR, 0x87u);
    uart_write(base, UART_IIR_FCR, 0xC7u);

    /* Restore trigger level 1 and internal loopback. */
    uart_write(base, UART_IIR_FCR, 0x07u);
    uart_write(base, UART_MCR, 0x10u);

    /* Exercise all implemented read-mux register selections. */
    (void)uart_read(base, UART_RBR_THR_DLL);
    (void)uart_read(base, UART_IER_DLM);
    (void)uart_read(base, UART_IIR_FCR);
    (void)uart_read(base, UART_LCR);
    (void)uart_read(base, UART_MCR);
    (void)uart_read(base, UART_LSR);
    (void)uart_read(base, UART_MSR);

    uart_write(base, UART_SCR, 0xA5u);
    value = uart_read(base, UART_SCR) & 0xFFu;

    if (value != 0xA5u)
        fail(fail_base | 0x03u);
}

static void test_modem_interrupt(uint32_t base, uint32_t fail_base)
{
    uint32_t msr;

    /* Clear old modem delta indications. */
    (void)uart_read(base, UART_MSR);

    /* Enable modem-status interrupt only. */
    uart_write(base, UART_IER_DLM, 0x08u);

    /*
     * Loopback mapping:
     * CTS<-RTS, DSR<-DTR, RI<-OUT1, DCD<-OUT2.
     * Raising all four MCR bits exercises DCTS, DDSR and DDCD.
     */
    uart_write(base, UART_MCR, 0x1Fu);
    delay_cycles(32u);

    if (wait_iir(base, IIR_MODEM, 10000u) == 0u)
        fail(fail_base | 0x10u);

    msr = uart_read(base, UART_MSR);

    if ((msr & 0x0Bu) != 0x0Bu)
        fail(fail_base | 0x11u);

    /*
     * Drop all loopback modem levels. RI high-to-low exercises TERI.
     */
    uart_write(base, UART_MCR, 0x10u);
    delay_cycles(32u);

    if (wait_iir(base, IIR_MODEM, 10000u) == 0u)
        fail(fail_base | 0x12u);

    msr = uart_read(base, UART_MSR);

    if ((msr & 0x0Fu) != 0x0Fu)
        fail(fail_base | 0x13u);

    uart_write(base, UART_IER_DLM, 0u);
}

static void test_thre_interrupt(uint32_t base, uint32_t fail_base)
{
    uart_write(base, UART_IIR_FCR, 0x07u);
    uart_write(base, UART_IER_DLM, 0x02u);

    if (wait_iir(base, IIR_THRE, 10000u) == 0u)
        fail(fail_base | 0x20u);

    uart_write(base, UART_IER_DLM, 0u);
}

static void test_rda_interrupt(uint32_t base, uint32_t fail_base)
{
    uint32_t value;

    uart_write(base, UART_IIR_FCR, 0x07u);
    uart_write(base, UART_MCR, 0x10u);
    uart_write(base, UART_IER_DLM, 0x01u);

    uart_write(base, UART_RBR_THR_DLL, 0x5Au);

    if (wait_iir(base, IIR_RDA, 200000u) == 0u)
        fail(fail_base | 0x30u);

    if (wait_lsr(base, LSR_DR, 200000u) == 0u)
        fail(fail_base | 0x31u);

    value = uart_read(base, UART_RBR_THR_DLL) & 0xFFu;

    if (value != 0x5Au)
        fail(fail_base | 0x32u);

    uart_write(base, UART_IER_DLM, 0u);
}

static void test_rls_overrun_interrupt(
    uint32_t base,
    uint32_t fail_base
)
{
    uint32_t index;
    uint32_t lsr;

    uart_write(base, UART_IIR_FCR, 0x07u);
    uart_write(base, UART_MCR, 0x10u);
    uart_write(base, UART_IER_DLM, 0x04u);

    /*
     * Do not drain RX. Sending more than the 16-byte FIFO depth creates
     * an RX overrun pulse and sets the sticky LSR OE indication.
     */
    for (index = 0u; index < 40u; index++)
        uart_write(base, UART_RBR_THR_DLL, index);

    if (wait_iir(base, IIR_RLS, 1000000u) == 0u)
        fail(fail_base | 0x40u);

    lsr = uart_read(base, UART_LSR);

    if ((lsr & LSR_OE) == 0u)
        fail(fail_base | 0x41u);

    uart_write(base, UART_IER_DLM, 0u);
    uart_write(base, UART_IIR_FCR, 0x07u);
}

static void test_uart(uint32_t base, uint32_t fail_base)
{
    configure_uart(base, fail_base);
    test_modem_interrupt(base, fail_base);
    test_thre_interrupt(base, fail_base);
    test_rda_interrupt(base, fail_base);
    test_rls_overrun_interrupt(base, fail_base);
}

int main(void)
{
    DEBUG_OUT = 0u;

    test_uart(UART0_BASE, 0xE8000000u);
    test_uart(UART1_BASE, 0xE9000000u);

    DEBUG_OUT = 0x00000001u;

    while (1) {
    }

    return 0;
}
