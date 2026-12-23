typedef unsigned int uint32_t;

#define DEBUG_OUT_ADDR 0x1000100Cu
#define DEBUG_OUT (*(volatile uint32_t *)DEBUG_OUT_ADDR)

static void test_fail(uint32_t code)
{
    DEBUG_OUT = code;

    while (1) {
        /* Preserve failure code for the testbench. */
    }
}

static void test_location(uint32_t address,
                          uint32_t pattern,
                          uint32_t error_code)
{
    volatile uint32_t *location =
        (volatile uint32_t *)address;

    *location = pattern;

    if (*location != pattern)
        test_fail(error_code);

    *location = ~pattern;

    if (*location != ~pattern)
        test_fail(error_code | 0x00000100u);

    *location = 0u;

    if (*location != 0u)
        test_fail(error_code | 0x00000200u);
}

int main(void)
{
    /*
     * Program SRAM banks:
     * bank 1 = 0x00011000–0x00011FFF
     * bank 2 = 0x00012000–0x00012FFF
     * bank 3 = 0x00013000–0x00013FFF
     *
     * The test executes from Program SRAM bank 0, so only unused
     * locations in banks 1–3 are modified.
     */
    test_location(0x00011100u, 0x1111A5A5u, 0xE1010000u);
    test_location(0x00012100u, 0x22225A5Au, 0xE1020000u);
    test_location(0x00013100u, 0x3333C3C3u, 0xE1030000u);

    /*
     * Data SRAM banks:
     * bank 1 = 0x00021000–0x00021FFF
     * bank 2 = 0x00022000–0x00022FFF
     * bank 3 = 0x00023000–0x00023FFF
     *
     * Keep clear of the stack near 0x00023FF0.
     */
    test_location(0x00021100u, 0x44443C3Cu, 0xE2010000u);
    test_location(0x00022100u, 0x55559696u, 0xE2020000u);
    test_location(0x00023100u, 0x66666969u, 0xE2030000u);

    DEBUG_OUT = 0x00000001u;

    while (1) {
        /* Successful completion loop. */
    }

    return 0;
}
