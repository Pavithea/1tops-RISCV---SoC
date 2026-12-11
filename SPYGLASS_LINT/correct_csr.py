from pathlib import Path
import shutil
import re

file = Path("rtl/csr_reg.v")
backup = Path("rtl/csr_reg_before_final_fix.v")

if not file.exists():
    raise SystemExit("ERROR: csr_reg.v not found")

shutil.copy2(file, backup)
code = file.read_text()

# 1. Confirm exactly one declaration of each function argument.
for declaration in (
    "input [11:0] csr_addr_i;",
    "input [31:0] mscratch_i;",
    "input [31:0] mip_value_i;"
):
    if code.count(declaration) != 1:
        raise SystemExit(
            f"ERROR: Expected exactly one declaration: {declaration}"
        )

# 2. Move mip_value declaration before the first function call.
mip_decl = "wire [31:0] mip_value;"

if code.count(mip_decl) != 1:
    raise SystemExit("ERROR: mip_value declaration count is not one")

code = code.replace(mip_decl, "", 1)

anchor = "reg [31:0] mscratch;"
if code.count(anchor) != 1:
    raise SystemExit("ERROR: Could not locate mscratch declaration")

code = code.replace(
    anchor,
    anchor + "\n\n    wire [31:0] mip_value;",
    1
)

# 3. Update all one-argument csr_read_value calls.
pattern = r"csr_read_value\((12'h[0-9a-fA-F]+|csr_addr)\)"

def fix_call(match):
    return (
        "csr_read_value("
        + match.group(1)
        + ", mscratch, mip_value)"
    )

code, count = re.subn(pattern, fix_call, code)

if count != 8:
    raise SystemExit(
        f"ERROR: Expected 8 calls to update, found {count}. "
        "Original file remains unchanged."
    )

# 4. Verify all calls have three arguments.
calls = re.findall(r"csr_read_value\(([^()]*)\)", code)

if len(calls) != 8:
    raise SystemExit("ERROR: Incorrect number of function calls")

if not all(len(call.split(",")) == 3 for call in calls):
    raise SystemExit("ERROR: A function call does not have three arguments")

# 5. Verify mip_value is declared before its first use.
if code.index(mip_decl) > code.index("csr_read_value("):
    raise SystemExit("ERROR: mip_value declaration is still too late")

file.write_text(code)

print("CSR correction completed.")
print("Updated function calls:", count)
print("Function argument declarations: verified")
print("mip_value declaration order: verified")
print("Backup:", backup)
