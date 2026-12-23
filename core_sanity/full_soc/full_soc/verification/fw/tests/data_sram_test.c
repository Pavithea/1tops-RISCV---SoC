typedef unsigned int uint32_t;

#define DEBUG_OUT_ADDR  0x1000100Cu
#define TEST_BASE_ADDR  0x00020100u
#define TEST_WORDS      64u

#define DEBUG_OUT (*(volatile uint32_t *)DEBUG_OUT_ADDR)
#define TEST_MEM  ((volatile uint32_t *)TEST_BASE_ADDR)

static void test_fail(uint32_t error_code)
{
    DEBUG_OUT = error_code;

    while (1) {
        /* Remain here so the testbench can observe the failure code. */
    }
}

int main(void)
{
    uint32_t bit;
    uint32_t index;
    uint32_t pattern;

    /*
     * Test 1: walking-one pattern on one Data SRAM word.
     */
    for (bit = 0u; bit < 32u; bit++) {
        pattern = 1u << bit;
        TEST_MEM[0] = pattern;

        if (TEST_MEM[0] != pattern)
            test_fail(0xE0010000u | bit);
    }

    /*
     * Test 2: walking-zero pattern on one Data SRAM word.
     */
    for (bit = 0u; bit < 32u; bit++) {
        pattern = ~(1u << bit);
        TEST_MEM[0] = pattern;

        if (TEST_MEM[0] != pattern)
            test_fail(0xE0020000u | bit);
    }

    /*
     * Test 3: write a unique pattern to 64 consecutive words.
     */
    for (index = 0u; index < TEST_WORDS; index++)
        TEST_MEM[index] = 0xA5A50000u ^ index;

    for (index = 0u; index < TEST_WORDS; index++) {
        pattern = 0xA5A50000u ^ index;

        if (TEST_MEM[index] != pattern)
            test_fail(0xE0030000u | index);
    }

    /*
     * Test 4: overwrite with the inverse pattern and read it back.
     */
    for (index = 0u; index < TEST_WORDS; index++)
        TEST_MEM[index] = ~(0xA5A50000u ^ index);

    for (index = 0u; index < TEST_WORDS; index++) {
        pattern = ~(0xA5A50000u ^ index);

        if (TEST_MEM[index] != pattern)
            test_fail(0xE0040000u | index);
    }

    /*
     * Clear the tested region after successful verification.
     */
    for (index = 0u; index < TEST_WORDS; index++)
        TEST_MEM[index] = 0u;

    /*
     * Firmware PASS indication.
     */
    DEBUG_OUT = 0x00000001u;

    while (1) {
        /* Successful completion loop. */
    }

    return 0;
}
