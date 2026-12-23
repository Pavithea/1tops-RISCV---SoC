typedef unsigned int uint32_t;

#define DEBUG_OUT_ADDR  0x1000100Cu
#define SPI_BASE        0x10002000u

#define SPI_CTRL_ADDR    (SPI_BASE + 0x00u)
#define SPI_STATUS_ADDR  (SPI_BASE + 0x04u)
#define SPI_TX_ADDR      (SPI_BASE + 0x08u)
#define SPI_RX_ADDR      (SPI_BASE + 0x0Cu)
#define SPI_CLKDIV_ADDR  (SPI_BASE + 0x10u)

#define DEBUG_OUT (*(volatile uint32_t *)DEBUG_OUT_ADDR)

#define SPI_CTRL   (*(volatile uint32_t *)SPI_CTRL_ADDR)
#define SPI_STATUS (*(volatile uint32_t *)SPI_STATUS_ADDR)
#define SPI_TX     (*(volatile uint32_t *)SPI_TX_ADDR)
#define SPI_RX     (*(volatile uint32_t *)SPI_RX_ADDR)
#define SPI_CLKDIV (*(volatile uint32_t *)SPI_CLKDIV_ADDR)

#define SPI_STATUS_BUSY 0x00000001u
#define SPI_STATUS_DONE 0x00000002u

static void test_fail(uint32_t code)
{
    DEBUG_OUT = code;

    while (1) {
    }
}

static uint32_t spi_transfer(uint32_t tx_byte,
                             uint32_t timeout,
                             uint32_t fail_base)
{
    uint32_t status;
    uint32_t rx_byte;

    /*
     * Writing CTRL clears any previous DONE/IRQ indication.
     */
    SPI_CTRL = 0u;

    if ((SPI_STATUS & SPI_STATUS_DONE) != 0u)
        test_fail(fail_base + 1u);

    SPI_TX = tx_byte & 0xFFu;

    if ((SPI_TX & 0xFFu) != (tx_byte & 0xFFu))
        test_fail(fail_base + 2u);

    /*
     * START one eight-bit SPI mode-0 transfer.
     */
    SPI_CTRL = 1u;

    do {
        status = SPI_STATUS;

        if ((status & SPI_STATUS_DONE) != 0u)
            break;

        timeout--;
    } while (timeout != 0u);

    if (timeout == 0u)
        test_fail(fail_base + 3u);

    if ((SPI_STATUS & SPI_STATUS_BUSY) != 0u)
        test_fail(fail_base + 4u);

    rx_byte = SPI_RX & 0xFFu;

    if (rx_byte != (tx_byte & 0xFFu))
        test_fail(fail_base + 5u);

    return rx_byte;
}

int main(void)
{
    DEBUG_OUT = 0u;

    /*
     * Verify the programmable clock-divider register.
     */
    SPI_CLKDIV = 2u;

    if ((SPI_CLKDIV & 0xFFFFu) != 2u)
        test_fail(0xE3000001u);

    /*
     * Mode-0 MOSI-to-MISO loopback patterns.
     */
    (void)spi_transfer(0x00u, 10000u, 0xE3010010u);
    (void)spi_transfer(0x55u, 10000u, 0xE3010020u);
    (void)spi_transfer(0xAAu, 10000u, 0xE3010030u);
    (void)spi_transfer(0xFFu, 10000u, 0xE3010040u);

    /*
     * Repeat with a different divider.
     */
    SPI_CLKDIV = 5u;

    if ((SPI_CLKDIV & 0xFFFFu) != 5u)
        test_fail(0xE3000002u);

    (void)spi_transfer(0x3Cu, 20000u, 0xE3020010u);
    (void)spi_transfer(0xC3u, 20000u, 0xE3020020u);
    (void)spi_transfer(0x69u, 20000u, 0xE3020030u);
    (void)spi_transfer(0x96u, 20000u, 0xE3020040u);

    DEBUG_OUT = 0x00000001u;

    while (1) {
    }

    return 0;
}
