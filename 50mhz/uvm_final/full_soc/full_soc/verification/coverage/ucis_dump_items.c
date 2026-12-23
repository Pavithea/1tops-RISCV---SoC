#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "ucis.h"
#include "ucis_cdns.h"

#define MAX_SCOPE_DEPTH 4096

static int disabled_stack[MAX_SCOPE_DEPTH];
static int domain_stack[MAX_SCOPE_DEPTH];
static int scope_depth = 0;

enum {
    DOMAIN_UNKNOWN = 0,
    DOMAIN_DU = 1,
    DOMAIN_INSTANCE = 2
};

static const char *domain_name(int domain)
{
    switch (domain) {
    case DOMAIN_DU:
        return "DU";
    case DOMAIN_INSTANCE:
        return "INSTANCE";
    default:
        return "UNKNOWN";
    }
}

static int scope_has_disabled_property(ucisScopeTypeT type)
{
    switch (type) {
    case UCIS_DU_MODULE:
    case UCIS_DU_ARCH:
    case UCIS_GENERATE:
    case UCIS_BLOCK:
    case UCIS_CLASS:
    case UCIS_INSTANCE:
    case UCIS_COVERGROUP:
    case UCIS_COVERINSTANCE:
    case UCIS_COVERPOINT:
    case UCIS_CROSS:
    case UCIS_ASSERT:
    case UCIS_COVER:
        return 1;

    default:
        return 0;
    }
}

static const char *category_name(ucisScopeTypeT type)
{
    switch (type) {
    case UCIS_COVBLOCK:
        return "COVBLOCK";

    case UCIS_EXPR:
        return "EXPRESSION";

    case UCIS_TOGGLE:
        return "TOGGLE";

    case UCIS_FSM:
    case UCIS_FSM_STATES:
    case UCIS_FSM_TRANS:
        return "FSM";

    case UCIS_CVGBINSCOPE:
    case UCIS_COVERGROUP:
    case UCIS_COVERINSTANCE:
    case UCIS_COVERPOINT:
    case UCIS_CROSS:
        return "FUNCTIONAL";

    case UCIS_ASSERT:
        return "ASSERTION";

    case UCIS_COVER:
        return "COVER";

    default:
        return "OTHER";
    }
}

static void sanitize(char *dst, size_t dst_size, const char *src)
{
    size_t i = 0;

    if (dst_size == 0)
        return;

    if (src == NULL)
        src = "<null>";

    while (*src != '\0' && i + 1 < dst_size) {
        char c = *src++;

        if (c == '\t' || c == '\n' || c == '\r')
            c = ' ';

        dst[i++] = c;
    }

    dst[i] = '\0';
}

static void push_scope(
    ucisT db,
    ucisScopeT scope,
    ucisCBReasonT reason
)
{
    int parent_disabled = 0;
    int current_disabled = 0;
    int parent_domain = DOMAIN_UNKNOWN;
    int current_domain = DOMAIN_UNKNOWN;
    ucisScopeTypeT type;

    if (scope_depth > 0) {
        parent_disabled = disabled_stack[scope_depth - 1];
        parent_domain = domain_stack[scope_depth - 1];
    }

    type = ucis_GetScopeType(db, scope);

    current_domain = parent_domain;

    if (reason == UCIS_REASON_DU)
        current_domain = DOMAIN_DU;
    else if (type == UCIS_INSTANCE)
        current_domain = DOMAIN_INSTANCE;

    if (scope_has_disabled_property(type)) {
        current_disabled =
            ucis_GetInternalIntProperty(
                db,
                scope,
                -1,
                UCIS_INT_IS_DISABLED
            );
    }

    if (scope_depth < MAX_SCOPE_DEPTH) {
        disabled_stack[scope_depth] =
            parent_disabled || current_disabled;
        domain_stack[scope_depth] = current_domain;
        scope_depth++;
    }
}

static void pop_scope(void)
{
    if (scope_depth > 0)
        scope_depth--;
}

static int current_scope_disabled(void)
{
    if (scope_depth <= 0)
        return 0;

    return disabled_stack[scope_depth - 1];
}

static int current_scope_domain(void)
{
    if (scope_depth <= 0)
        return DOMAIN_UNKNOWN;

    return domain_stack[scope_depth - 1];
}

static void dump_coveritem(
    ucisT db,
    ucisScopeT scope,
    int cover_index
)
{
    char *item_name = NULL;
    char safe_hier[8192];
    char safe_item[4096];
    char safe_file[8192];

    const char *hier_name;
    const char *category;
    const char *source_file = "<unknown>";

    ucisCoverDataT cover_data = {0};
    ucisSourceInfoT source_info = {0};
    ucisScopeTypeT type;

    int disabled;
    int unreachable = 0;
    int eligible = 1;
    int covered = 0;

    type = ucis_GetScopeType(db, scope);
    category = category_name(type);

    if (type == UCIS_CVGBINSCOPE) {
        if (ucis_GetIntProperty(
                db,
                scope,
                cover_index,
                UCIS_INT_CVG_ATLEAST
            ) == 0) {
            return;
        }
    }

    disabled = current_scope_disabled();

    if ((type == UCIS_COVBLOCK) || (type == UCIS_EXPR)) {
        unreachable =
            ucis_GetInternalIntProperty(
                db,
                scope,
                cover_index,
                UCIS_INT_IS_UNREACHABLE
            );
    }

    if (ucis_GetCoverData(
            db,
            scope,
            cover_index,
            &item_name,
            &cover_data,
            &source_info
        ) != 0) {
        return;
    }

    if (disabled || unreachable)
        eligible = 0;

    if (eligible && cover_data.data.int32 > 0)
        covered = 1;

    hier_name =
        ucis_GetStringProperty(
            db,
            scope,
            -1,
            UCIS_STR_SCOPE_HIER_NAME
        );

    if (source_info.filehandle) {
        source_file =
            ucis_GetFileName(db, source_info.filehandle);
    }

    sanitize(safe_hier, sizeof(safe_hier), hier_name);
    sanitize(safe_item, sizeof(safe_item), item_name);
    sanitize(safe_file, sizeof(safe_file), source_file);

    printf(
        "%s\t%s\t%d\t%s\t%d\t%s\t%d\t%d\t%d\t%d\t%s\t%d\n",
        category,
        domain_name(current_scope_domain()),
        (int)type,
        safe_hier,
        cover_index,
        safe_item,
        eligible,
        covered,
        unreachable ? 1 : 0,
        disabled ? 1 : 0,
        safe_file,
        source_info.line
    );
}

static ucisCBReturnT dump_callback(
    void *userdata,
    ucisCBDataT *cbdata
)
{
    (void)userdata;

    switch (cbdata->reason) {
    case UCIS_REASON_DU:
    case UCIS_REASON_SCOPE:
        push_scope(
            cbdata->db,
            cbdata->obj,
            cbdata->reason
        );
        break;

    case UCIS_REASON_ENDSCOPE:
        pop_scope();
        break;

    case UCIS_REASON_CVBIN:
        dump_coveritem(
            cbdata->db,
            cbdata->obj,
            cbdata->coverindex
        );
        break;

    default:
        break;
    }

    return UCIS_SCAN_CONTINUE;
}

int main(int argc, char **argv)
{
    ucisT db;

    if (argc != 2) {
        fprintf(stderr, "Usage: %s <coverage.ucd>\n", argv[0]);
        return 1;
    }

    db = ucis_Open(argv[1]);

    if (db == NULL) {
        fprintf(
            stderr,
            "ERROR: unable to open UCIS database: %s\n",
            argv[1]
        );
        return 2;
    }

    scope_depth = 0;

    printf(
        "CATEGORY\tDOMAIN\tTYPE\tHIERARCHY\tINDEX\tITEM\t"
        "ELIGIBLE\tCOVERED\tUNREACHABLE\tDISABLED\t"
        "SOURCE_FILE\tSOURCE_LINE\n"
    );

    ucis_CallBack(db, NULL, dump_callback, NULL);

    if (ucis_Close(db) != 0) {
        fprintf(stderr, "ERROR: failed to close UCIS database\n");
        return 3;
    }

    return 0;
}
