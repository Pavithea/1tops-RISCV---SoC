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

#define LSR_DR           0x01u
#define LSR_OE           0x02u
#define LSR_PE           0x04u
#define LSR_FE           0x08u
#define LSR_BI           0x10u
#define LSR_ERROR_MASK   (LSR_OE | LSR_PE | LSR_FE | LSR_BI)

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

static void fail(uint32_t code)
{
    DEBUG_OUT = code;

    while (1) {
    }
}

static void delay_loop(uint32_t count)
{
    volatile uint32_t index;

    for (index = 0u; index < count; index++) {
    }
}

static void uart_prepare(
    uint32_t base,
    uint32_t lcr
)
{
    /*
     * Select divisor latch and program divisor=2.
     * baud_tick_x16 therefore alternates between active and inactive
     * clock cycles, covering both sides of its RTL conditions.
     */
    uart_write(base, UART_LCR, 0x83u);
    uart_write(base, UART_RBR_THR_DLL, 0x02u);
    uart_write(base, UART_IER_DLM, 0x00u);

    /*
     * External RX mode, interrupts disabled, FIFOs enabled/reset.
     */
    uart_write(base, UART_LCR, lcr);
    uart_write(base, UART_MCR, 0x00u);
    uart_write(base, UART_IER_DLM, 0x00u);
    uart_write(base, UART_IIR_FCR, 0x07u);

    /*
     * Clear any previously sticky LSR error indications.
     */
    (void)uart_read(base, UART_LSR);
}

static uint32_t wait_for_received_byte(
    uint32_t base,
    uint32_t fail_code
)
{
    uint32_t timeout;
    uint32_t status;

    timeout = 200000u;

    while (timeout != 0u) {
        status = uart_read(base, UART_LSR);

        if ((status & LSR_DR) != 0u)
            return status;

        timeout--;
    }

    fail(fail_code);
    return 0u;
}

static void check_received_frame(
    uint32_t base,
    uint32_t expected_data,
    uint32_t required_errors,
    uint32_t forbidden_errors,
    uint32_t fail_base
)
{
    uint32_t status;
    uint32_t received;

    status = wait_for_received_byte(base, fail_base + 1u);

    if ((status & required_errors) != required_errors)
        fail(fail_base + 2u);

    if ((status & forbidden_errors) != 0u)
        fail(fail_base + 3u);

    received = uart_read(base, UART_RBR_THR_DLL) & 0xFFu;

    if (received != expected_data)
        fail(fail_base + 4u);
}

static void run_uart_tests(
    uint32_t base,
    uint32_t marker_prefix,
    uint32_t fail_prefix
)
{
    uint32_t status;

    /*
     * Stage 1: false-start glitch.
     * The testbench briefly drives RX low and returns it high before
     * the receiver's start-bit confirmation sample.
     */
    uart_prepare(base, 0x03u);
    DEBUG_OUT = marker_prefix | 0x01u;
    delay_loop(2000u);

    status = uart_read(base, UART_LSR);

    if ((status & (LSR_DR | LSR_ERROR_MASK)) != 0u)
        fail(fail_prefix | 0x01u);

    /*
     * Stage 2: valid 8-bit frame with two stop bits.
     * This reaches ST_STOP2 while divisor=2.
     */
    uart_prepare(base, 0x07u);
    DEBUG_OUT = marker_prefix | 0x02u;

    check_received_frame(
        base,
        0x3Cu,
        0u,
        LSR_ERROR_MASK,
        fail_prefix | 0x0200u
    );

    /*
     * Stage 3: 8-bit even-parity frame with deliberately wrong parity.
     */
    uart_prepare(base, 0x1Bu);
    DEBUG_OUT = marker_prefix | 0x03u;

    check_received_frame(
        base,
        0xA5u,
        LSR_PE,
        LSR_OE | LSR_FE | LSR_BI,
        fail_prefix | 0x0300u
    );

    /*
     * Stage 4: nonzero data with a low stop bit.
     * Framing error must assert, but break detection must remain clear.
     */
    uart_prepare(base, 0x03u);
    DEBUG_OUT = marker_prefix | 0x04u;

    check_received_frame(
        base,
        0x5Au,
        LSR_FE,
        LSR_OE | LSR_PE | LSR_BI,
        fail_prefix | 0x0400u
    );

    /*
     * Stage 5: zero data with a low stop bit.
     * This must produce both framing error and break detection.
     */
    uart_prepare(base, 0x03u);
    DEBUG_OUT = marker_prefix | 0x05u;

    check_received_frame(
        base,
        0x00u,
        LSR_FE | LSR_BI,
        LSR_OE | LSR_PE,
        fail_prefix | 0x0500u
    );
}

int main(void)
{
    DEBUG_OUT = 0u;

    run_uart_tests(
        UART0_BASE,
        0xA1000000u,
        0xE4100000u
    );

    run_uart_tests(
        UART1_BASE,
        0xA2000000u,
        0xE4200000u
    );

    DEBUG_OUT = 0x00000001u;

    while (1) {
    }

    return 0;
}
