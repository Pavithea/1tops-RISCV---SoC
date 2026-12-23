typedef unsigned int uint32_t;

#define DEBUG_OUT_ADDR  0x1000100Cu

#define UART0_BASE      0x10003000u
#define UART1_BASE      0x10004000u

#define UART_RBR_THR_DLL 0x00u
#define UART_IER_DLM     0x04u
#define UART_IIR_FCR     0x08u
#define UART_LCR         0x0Cu
#define UART_MCR         0x10u
#define UART_LSR         0x14u
#define UART_SCR         0x1Cu

#define LSR_DR           0x01u
#define LSR_THRE         0x20u

#define DEBUG_OUT (*(volatile uint32_t *)DEBUG_OUT_ADDR)

static inline void uart_write(uint32_t base,
                              uint32_t offset,
                              uint32_t value)
{
    *(volatile uint32_t *)(base + offset) = value;
}

static inline uint32_t uart_read(uint32_t base,
                                 uint32_t offset)
{
    return *(volatile uint32_t *)(base + offset);
}

static void test_fail(uint32_t code)
{
    DEBUG_OUT = code;

    while (1) {
    }
}

static uint32_t uart_wait_status(uint32_t base,
                                 uint32_t mask,
                                 uint32_t timeout)
{
    while (timeout != 0u) {
        if ((uart_read(base, UART_LSR) & mask) != 0u)
            return 1u;

        timeout--;
    }

    return 0u;
}

static void uart_init_loopback(uint32_t base,
                               uint32_t scratch_value,
                               uint32_t fail_code)
{
    /*
     * Disable UART interrupts.
     */
    uart_write(base, UART_IER_DLM, 0u);

    /*
     * DLAB=1, 8-bit word length.
     */
    uart_write(base, UART_LCR, 0x83u);

    /*
     * Divisor = 1.
     */
    uart_write(base, UART_RBR_THR_DLL, 0x01u);
    uart_write(base, UART_IER_DLM,     0x00u);

    /*
     * DLAB=0, 8 data bits, no parity, one stop bit.
     */
    uart_write(base, UART_LCR, 0x03u);

    /*
     * Enable FIFO and reset both RX and TX FIFOs.
     */
    uart_write(base, UART_IIR_FCR, 0x07u);

    /*
     * MCR bit 4 enables internal UART loopback.
     */
    uart_write(base, UART_MCR, 0x10u);

    /*
     * Verify scratch-register accessibility.
     */
    uart_write(base, UART_SCR, scratch_value);

    if ((uart_read(base, UART_SCR) & 0xFFu) != scratch_value)
        test_fail(fail_code);
}

static void uart_test_byte(uint32_t base,
                           uint32_t tx_value,
                           uint32_t fail_base)
{
    uint32_t rx_value;

    /*
     * Wait until the transmitter holding register is empty.
     */
    if (uart_wait_status(base, LSR_THRE, 100000u) == 0u)
        test_fail(fail_base + 1u);

    /*
     * Transmit one byte through the internal loopback path.
     */
    uart_write(base, UART_RBR_THR_DLL, tx_value);

    /*
     * Wait until the byte reaches the RX FIFO.
     */
    if (uart_wait_status(base, LSR_DR, 100000u) == 0u)
        test_fail(fail_base + 2u);

    rx_value = uart_read(base, UART_RBR_THR_DLL) & 0xFFu;

    if (rx_value != tx_value)
        test_fail(fail_base + 3u);
}

int main(void)
{
    DEBUG_OUT = 0u;

    uart_init_loopback(UART0_BASE, 0x5Au, 0xE2000001u);
    uart_init_loopback(UART1_BASE, 0xA5u, 0xE2000002u);

    /*
     * UART0 loopback patterns.
     */
    uart_test_byte(UART0_BASE, 0x00u, 0xE2010010u);
    uart_test_byte(UART0_BASE, 0x55u, 0xE2010020u);
    uart_test_byte(UART0_BASE, 0xAAu, 0xE2010030u);
    uart_test_byte(UART0_BASE, 0xFFu, 0xE2010040u);

    /*
     * UART1 loopback patterns.
     */
    uart_test_byte(UART1_BASE, 0x3Cu, 0xE2020010u);
    uart_test_byte(UART1_BASE, 0xC3u, 0xE2020020u);
    uart_test_byte(UART1_BASE, 0x69u, 0xE2020030u);
    uart_test_byte(UART1_BASE, 0x96u, 0xE2020040u);

    DEBUG_OUT = 0x00000001u;

    while (1) {
    }

    return 0;
}
