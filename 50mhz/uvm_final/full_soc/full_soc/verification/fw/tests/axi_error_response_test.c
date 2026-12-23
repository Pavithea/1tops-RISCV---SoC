typedef unsigned int uint32_t;

#define DEBUG_OUT_ADDR       0x1000100Cu

#define BOOT_ROM_TEST_ADDR   0x00000000u
#define UNMAPPED_TEST_ADDR   0x30000000u

#define DEBUG_OUT (*(volatile uint32_t *)DEBUG_OUT_ADDR)

volatile uint32_t axi_error_trap_count;
volatile uint32_t axi_error_mcause_log[3];
volatile uint32_t axi_error_mtval_log[3];
volatile uint32_t axi_error_mepc_log[3];
volatile uint32_t axi_error_read_sink;

extern void axi_error_trap_entry(void);

static inline void write_mtvec(uint32_t value)
{
    __asm__ volatile (
        "csrw mtvec, %0"
        :
        : "r"(value)
        : "memory"
    );
}

static void fail(uint32_t code)
{
    DEBUG_OUT = code;

    while (1) {
    }
}

static void clear_trap_log(void)
{
    uint32_t index;

    axi_error_trap_count = 0u;
    axi_error_read_sink = 0u;

    for (index = 0u; index < 3u; index++) {
        axi_error_mcause_log[index] = 0u;
        axi_error_mtval_log[index] = 0u;
        axi_error_mepc_log[index] = 0u;
    }
}

static void trigger_boot_rom_write(void)
{
    /*
     * Boot ROM is readable but not writable.
     * Expected exception:
     *   mcause = 7, store/AMO access fault
     *   mtval  = 0x00000000
     */
    uint32_t value = 0xA5A55A5Au;

    /*
     * Use explicit assembly because dereferencing C address zero is
     * undefined behavior and GCC may replace subsequent code with EBREAK.
     */
    __asm__ volatile (
        "sw %0, 0(zero)"
        :
        : "r"(value)
        : "memory"
    );
}

static void trigger_unmapped_read(void)
{
    /*
     * The interconnect directly generates AXI SLVERR because this
     * address is outside every implemented slave window.
     * Expected exception:
     *   mcause = 5, load access fault
     *   mtval  = 0x30000000
     */
    axi_error_read_sink =
        *(volatile uint32_t *)UNMAPPED_TEST_ADDR;
}

static void trigger_unmapped_write(void)
{
    /*
     * This reaches the interconnect's direct write-error response:
     *   WR_COLLECT -> WR_RESP.
     *
     * Expected exception:
     *   mcause = 7, store/AMO access fault
     *   mtval  = 0x30000000
     */
    *(volatile uint32_t *)UNMAPPED_TEST_ADDR = 0x5AA5C33Cu;
}

static void verify_fault(
    uint32_t index,
    uint32_t expected_cause,
    uint32_t expected_mtval,
    uint32_t fail_base
)
{
    if (axi_error_mcause_log[index] != expected_cause)
        fail(fail_base + 1u);

    if (axi_error_mtval_log[index] != expected_mtval)
        fail(fail_base + 2u);

    /*
     * All faulting instructions must originate in Program SRAM.
     */
    if (
        axi_error_mepc_log[index] < 0x00010000u ||
        axi_error_mepc_log[index] >= 0x00014000u
    ) {
        fail(fail_base + 3u);
    }

    /*
     * RV32I instructions are four-byte aligned.
     */
    if ((axi_error_mepc_log[index] & 0x3u) != 0u)
        fail(fail_base + 4u);
}

int main(void)
{
    DEBUG_OUT = 0u;

    clear_trap_log();

    /*
     * Direct-mode machine trap vector.
     */
    write_mtvec((uint32_t)&axi_error_trap_entry);

    /*
     * Fault 0: routed write to read-only Boot ROM.
     */
    trigger_boot_rom_write();

    if (axi_error_trap_count != 1u)
        fail(0xE5000010u);

    /*
     * Fault 1: direct interconnect read-error response.
     */
    trigger_unmapped_read();

    if (axi_error_trap_count != 2u)
        fail(0xE5000020u);

    /*
     * Fault 2: direct interconnect write-error response.
     */
    trigger_unmapped_write();

    if (axi_error_trap_count != 3u)
        fail(0xE5000030u);

    verify_fault(
        0u,
        7u,
        BOOT_ROM_TEST_ADDR,
        0xE5010000u
    );

    verify_fault(
        1u,
        5u,
        UNMAPPED_TEST_ADDR,
        0xE5020000u
    );

    verify_fault(
        2u,
        7u,
        UNMAPPED_TEST_ADDR,
        0xE5030000u
    );

    /*
     * Ensure all three faulting instructions had distinct PCs.
     */
    if (
        axi_error_mepc_log[0] == axi_error_mepc_log[1] ||
        axi_error_mepc_log[0] == axi_error_mepc_log[2] ||
        axi_error_mepc_log[1] == axi_error_mepc_log[2]
    ) {
        fail(0xE5040001u);
    }

    DEBUG_OUT = 0x00000001u;

    while (1) {
    }

    return 0;
}
