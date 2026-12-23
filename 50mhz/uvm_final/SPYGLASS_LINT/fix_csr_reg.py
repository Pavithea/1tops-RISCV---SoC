import re
import shutil
from pathlib import Path

rtl_file = Path("rtl/csr_reg.v")
backup_file = Path("rtl/csr_reg_backup.v")

if not rtl_file.exists():
    raise SystemExit(f"ERROR: {rtl_file} not found")

# Preserve the original RTL before modifying it.
shutil.copy2(rtl_file, backup_file)

code = rtl_file.read_text()

# 1. Update the csr_read_value function declaration.
pattern = (
    r"(function\s+\[31:0\]\s+csr_read_value\s*;\s*"
    r"input\s+\[11:0\]\s+csr_addr_i\s*;)"
)

replacement = (
    r"\1\n"
    r"        input [31:0] mscratch_i;\n"
    r"        input [31:0] mip_value_i;"
)

code, declaration_count = re.subn(
    pattern, replacement, code, count=1
)

if declaration_count != 1:
    raise SystemExit(
        "ERROR: Could not identify the original csr_read_value "
        "function declaration. Original file remains backed up."
    )

# 2. Update every one-argument csr_read_value() call.
def update_call(match):
    arguments = match.group(1).strip()

    # Do not modify calls that already have multiple arguments.
    if "," in arguments:
        return match.group(0)

    return (
        "csr_read_value("
        + arguments
        + ", mscratch, mip_value)"
    )

code, call_count = re.subn(
    r"csr_read_value\(([^()]*)\)",
    update_call,
    code
)

if call_count != 8:
    raise SystemExit(
        f"ERROR: Expected 8 csr_read_value calls; "
        f"found {call_count}. Original backup is available."
    )

# 3. Save the complete corrected RTL.
rtl_file.write_text(code)

# 4. Verify the resulting function calls.
calls = re.findall(r"csr_read_value\(([^()]*)\)", code)

if len(calls) != 8 or not all(
    len(args.split(",")) == 3 for args in calls
):
    shutil.copy2(backup_file, rtl_file)
    raise SystemExit(
        "ERROR: Verification failed. Original RTL restored."
    )

print("CSR RTL correction completed successfully.")
print(f"Original backup : {backup_file}")
print(f"Corrected file  : {rtl_file}")
print(f"Function calls  : {len(calls)}")
