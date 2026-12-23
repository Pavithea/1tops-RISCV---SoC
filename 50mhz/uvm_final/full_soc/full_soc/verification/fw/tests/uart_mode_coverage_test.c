typedef unsigned int uint32_t;

#define DEBUG_OUT_ADDR   0x1000100Cu

#define UART0_BASE       0x10003000u
#define UART1_BASE       0x10004000u

#define UART_RBR_THR_DLL 0x00u
#define UART_IER_DLM     0x04u
#define UART_IIR_FCR     0x08u
#define UART_LCR         0x0Cu
#define UART_MCR         0x10u
#define UART_LSR         0x14u
#define UART_SCR         0x1Cu

#define LSR_DR           0x01u
#define LSR_OE           0x02u
#define LSR_PE           0x04u
#define LSR_FE           0x08u
#define LSR_BI           0x10u
#define LSR_THRE         0x20u
#define LSR_TEMT         0x40u

#define LSR_RX_ERRORS    (LSR_OE | LSR_PE | LSR_FE | LSR_BI)

#define DEBUG_OUT (*(volatile uint32_t *)DEBUG_OUT_ADDR)

static inline void uart_write(
    uint32_t base,
    uint32_t offset,
    uint32_t value
)
{
    *(volatile uint32_t *)(base + offset) = value;
}

static inline uint32_t uart_read(
    uint32_t base,
    uint32_t offset
)
{
    return *(volatile uint32_t *)(base + offset);
}

static void test_fail(uint32_t code)
{
    DEBUG_OUT = code;

    while (1) {
    }
}

static uint32_t uart_wait_all(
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

static void uart_init_loopback(
    uint32_t base,
    uint32_t scratch,
    uint32_t fail_code
)
{
    /*
     * Disable UART interrupts.
     */
    uart_write(base, UART_IER_DLM, 0u);

    /*
     * DLAB=1 and divisor=2.
     * This produces alternating baud_tick_x16 high/low cycles and
     * exercises both outcomes in every UART TX state.
     */
    uart_write(base, UART_LCR, 0x83u);
    uart_write(base, UART_RBR_THR_DLL, 0x02u);
    uart_write(base, UART_IER_DLM, 0x00u);

    /*
     * Return to 8N1 before enabling FIFO and loopback.
     */
    uart_write(base, UART_LCR, 0x03u);
    uart_write(base, UART_IIR_FCR, 0x07u);
    uart_write(base, UART_MCR, 0x10u);

    uart_write(base, UART_SCR, scratch);

    if ((uart_read(base, UART_SCR) & 0xFFu) != scratch)
        test_fail(fail_code);
}

static void uart_test_mode(
    uint32_t base,
    uint32_t lcr,
    uint32_t tx_value,
    uint32_t data_mask,
    uint32_t fail_base
)
{
    uint32_t status;
    uint32_t rx_value;

    /*
     * Do not change framing while an earlier character is active.
     */
    if (uart_wait_all(
            base,
            LSR_THRE | LSR_TEMT,
            200000u
        ) == 0u) {
        test_fail(fail_base + 1u);
    }

    /*
     * Select word length, parity and stop-bit configuration.
     */
    uart_write(base, UART_LCR, lcr);

    /*
     * Clear both FIFOs before each independent mode test.
     */
    uart_write(base, UART_IIR_FCR, 0x07u);

    /*
     * Transmit through the internal serial loopback.
     */
    uart_write(base, UART_RBR_THR_DLL, tx_value);

    if (uart_wait_all(base, LSR_DR, 200000u) == 0u)
        test_fail(fail_base + 2u);

    status = uart_read(base, UART_LSR);

    if ((status & LSR_RX_ERRORS) != 0u)
        test_fail(fail_base + 3u);

    rx_value = uart_read(base, UART_RBR_THR_DLL) & data_mask;

    if (rx_value != (tx_value & data_mask))
        test_fail(fail_base + 4u);
}

static void uart_run_mode_matrix(
    uint32_t base,
    uint32_t fail_base
)
{
    /*
     * LCR[1:0] word length:
     * 00=5 bits, 01=6 bits, 10=7 bits, 11=8 bits.
     */
    uart_test_mode(base, 0x00u, 0x15u, 0x1Fu, fail_base + 0x010u);
    uart_test_mode(base, 0x01u, 0x2Au, 0x3Fu, fail_base + 0x020u);
    uart_test_mode(base, 0x02u, 0x55u, 0x7Fu, fail_base + 0x030u);
    uart_test_mode(base, 0x03u, 0xA5u, 0xFFu, fail_base + 0x040u);

    /*
     * Eight data bits and two stop bits.
     */
    uart_test_mode(base, 0x07u, 0x3Cu, 0xFFu, fail_base + 0x050u);

    /*
     * Odd and even parity.
     */
    uart_test_mode(base, 0x0Bu, 0x96u, 0xFFu, fail_base + 0x060u);
    uart_test_mode(base, 0x1Bu, 0x69u, 0xFFu, fail_base + 0x070u);

    /*
     * Stick parity:
     * 0x2B = mark parity, 0x3B = space parity.
     */
    uart_test_mode(base, 0x2Bu, 0xC3u, 0xFFu, fail_base + 0x080u);
    uart_test_mode(base, 0x3Bu, 0x5Au, 0xFFu, fail_base + 0x090u);

    /*
     * Combined 5-bit, even parity and two-stop-bit mode.
     */
    uart_test_mode(base, 0x1Cu, 0x1Bu, 0x1Fu, fail_base + 0x0A0u);
}

int main(void)
{
    DEBUG_OUT = 0u;

    uart_init_loopback(
        UART0_BASE,
        0x5Au,
        0xE3000001u
    );

    uart_init_loopback(
        UART1_BASE,
        0xA5u,
        0xE3000002u
    );

    uart_run_mode_matrix(UART0_BASE, 0xE3010000u);
    uart_run_mode_matrix(UART1_BASE, 0xE3020000u);

    DEBUG_OUT = 0x00000001u;

    while (1) {
    }

    return 0;
}
