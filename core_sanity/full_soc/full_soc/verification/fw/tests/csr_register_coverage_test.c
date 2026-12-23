typedef unsigned int uint32_t;

#define DEBUG_OUT_ADDR 0x1000100Cu
#define DEBUG_OUT (*(volatile uint32_t *)DEBUG_OUT_ADDR)

#define CSR_READ(csr_number, destination) \
    __asm__ volatile (                    \
        "csrr %0, " #csr_number           \
        : "=r"(destination)               \
    )

#define CSR_WRITE(csr_number, source) \
    __asm__ volatile (                \
        "csrw " #csr_number ", %0"    \
        :                              \
        : "r"(source)                  \
    )

static void test_fail(uint32_t code)
{
    DEBUG_OUT = code;

    while (1) {
        /* Preserve failure code for the testbench. */
    }
}

static void expect_value(uint32_t actual,
                         uint32_t expected,
                         uint32_t error_code)
{
    if (actual != expected)
        test_fail(error_code);
}

int main(void)
{
    uint32_t value;

    /*
     * misa is implemented as WARL zero.
     * Exercise both its read and legal no-effect write branches.
     */
    CSR_READ(0x301, value);
    expect_value(value, 0x00000000u, 0xE8010001u);

    CSR_WRITE(0x301, 0xFFFFFFFFu);
    CSR_READ(0x301, value);
    expect_value(value, 0x00000000u, 0xE8010002u);

    /*
     * RV32 mstatush is implemented as WARL zero.
     */
    CSR_READ(0x310, value);
    expect_value(value, 0x00000000u, 0xE8020001u);

    CSR_WRITE(0x310, 0xFFFFFFFFu);
    CSR_READ(0x310, value);
    expect_value(value, 0x00000000u, 0xE8020002u);

    /*
     * mscratch is a full 32-bit read/write CSR.
     */
    CSR_READ(0x340, value);

    CSR_WRITE(0x340, 0xA5A55A5Au);
    CSR_READ(0x340, value);
    expect_value(value, 0xA5A55A5Au, 0xE8030001u);

    /*
     * Exercise software writes to mcause and mtval.
     */
    CSR_WRITE(0x342, 0x12345678u);
    CSR_READ(0x342, value);
    expect_value(value, 0x12345678u, 0xE8040001u);

    CSR_WRITE(0x343, 0x89ABCDEFu);
    CSR_READ(0x343, value);
    expect_value(value, 0x89ABCDEFu, 0xE8050001u);

    /*
     * mip is a live reflection of interrupt sources. Writes are legal
     * but have no effect. No interrupt source should be pending here.
     */
    CSR_READ(0x344, value);
    expect_value(value, 0x00000000u, 0xE8060001u);

    CSR_WRITE(0x344, 0xFFFFFFFFu);
    CSR_READ(0x344, value);
    expect_value(value, 0x00000000u, 0xE8060002u);

    /*
     * Read all implemented machine identification/configuration CSRs.
     * This implementation hardwires each value to zero.
     */
    CSR_READ(0xF11, value); /* mvendorid */
    expect_value(value, 0x00000000u, 0xE8110001u);

    CSR_READ(0xF12, value); /* marchid */
    expect_value(value, 0x00000000u, 0xE8120001u);

    CSR_READ(0xF13, value); /* mimpid */
    expect_value(value, 0x00000000u, 0xE8130001u);

    CSR_READ(0xF14, value); /* mhartid */
    expect_value(value, 0x00000000u, 0xE8140001u);

    CSR_READ(0xF15, value); /* mconfigptr */
    expect_value(value, 0x00000000u, 0xE8150001u);

    /*
     * Restore writable diagnostic CSRs before reporting success.
     */
    CSR_WRITE(0x340, 0x00000000u);
    CSR_WRITE(0x342, 0x00000000u);
    CSR_WRITE(0x343, 0x00000000u);

    DEBUG_OUT = 0x00000001u;

    while (1) {
        /* Successful completion loop. */
    }

    return 0;
}
