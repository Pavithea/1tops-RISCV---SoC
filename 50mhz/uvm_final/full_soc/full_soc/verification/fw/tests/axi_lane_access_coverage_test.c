typedef unsigned int   uint32_t;
typedef signed int     int32_t;
typedef unsigned short uint16_t;
typedef signed short   int16_t;
typedef unsigned char  uint8_t;
typedef signed char    int8_t;

#define DEBUG_OUT_ADDR 0x1000100Cu
#define TEST_BASE_ADDR 0x00020100u

#define DEBUG_OUT (*(volatile uint32_t *)DEBUG_OUT_ADDR)

static void test_fail(uint32_t code)
{
    DEBUG_OUT = code;

    while (1) {
    }
}

int main(void)
{
    volatile uint32_t *word_ptr =
        (volatile uint32_t *)TEST_BASE_ADDR;

    volatile uint8_t *byte_u =
        (volatile uint8_t *)TEST_BASE_ADDR;

    volatile int8_t *byte_s =
        (volatile int8_t *)TEST_BASE_ADDR;

    volatile uint16_t *half_u_upper =
        (volatile uint16_t *)(TEST_BASE_ADDR + 2u);

    volatile int16_t *half_s_upper =
        (volatile int16_t *)(TEST_BASE_ADDR + 2u);

    uint32_t value_u;
    int32_t value_s;

    /*
     * Establish a known aligned word:
     * address +0 = 0x44
     * address +1 = 0x33
     * address +2 = 0x22
     * address +3 = 0x11
     */
    *word_ptr = 0x11223344u;

    /*
     * Exercise SB write-data alignment and WSTRB generation for
     * byte lanes 1, 2 and 3.
     */
    byte_u[1] = 0x80u;
    byte_u[2] = 0x7Fu;
    byte_u[3] = 0xA5u;

    if (*word_ptr != 0xA57F8044u)
        test_fail(0xEA010001u);

    /*
     * Exercise LB and LBU formatting from byte lane 1.
     */
    value_s = (int32_t)byte_s[1];
    value_u = (uint32_t)byte_u[1];

    if (value_s != -128)
        test_fail(0xEA010002u);

    if (value_u != 0x80u)
        test_fail(0xEA010003u);

    /*
     * Exercise LB and LBU formatting from byte lane 2.
     */
    value_s = (int32_t)byte_s[2];
    value_u = (uint32_t)byte_u[2];

    if (value_s != 127)
        test_fail(0xEA010004u);

    if (value_u != 0x7Fu)
        test_fail(0xEA010005u);

    /*
     * Exercise LB and LBU formatting from byte lane 3.
     */
    value_s = (int32_t)byte_s[3];
    value_u = (uint32_t)byte_u[3];

    if (value_s != -91)
        test_fail(0xEA010006u);

    if (value_u != 0xA5u)
        test_fail(0xEA010007u);

    /*
     * Exercise SH write-data alignment and WSTRB generation for
     * the upper halfword at address offset 2.
     */
    *half_u_upper = 0x80F1u;

    if (*word_ptr != 0x80F18044u)
        test_fail(0xEA010008u);

    /*
     * Exercise LH and LHU formatting from the upper halfword.
     */
    value_s = (int32_t)(*half_s_upper);
    value_u = (uint32_t)(*half_u_upper);

    if (value_s != -32527)
        test_fail(0xEA010009u);

    if (value_u != 0x80F1u)
        test_fail(0xEA01000Au);

    /*
     * Restore the location after successful verification.
     */
    *word_ptr = 0u;

    DEBUG_OUT = 0x00000001u;

    while (1) {
    }

    return 0;
}
