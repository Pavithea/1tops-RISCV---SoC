#include <stdio.h>
#include <stdlib.h>

#include "ucis.h"
#include "ucis_cdns.h"

typedef struct {
    unsigned long long eligible;
    unsigned long long covered;
    unsigned long long unreachable;
    unsigned long long disabled;
} cov_stat_t;

static cov_stat_t block_stat;
static cov_stat_t expr_stat;
static cov_stat_t toggle_stat;
static cov_stat_t fsm_stat;
static cov_stat_t functional_stat;
static cov_stat_t assertion_stat;
static cov_stat_t cover_stat;
static cov_stat_t other_stat;

#define MAX_SCOPE_DEPTH 4096

static int disabled_stack[MAX_SCOPE_DEPTH];
static int scope_depth = 0;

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

static cov_stat_t *select_stat(ucisScopeTypeT type)
{
    switch (type) {
    case UCIS_COVBLOCK:
        return &block_stat;

    case UCIS_EXPR:
        return &expr_stat;

    case UCIS_TOGGLE:
        return &toggle_stat;

    case UCIS_FSM:
    case UCIS_FSM_STATES:
    case UCIS_FSM_TRANS:
        return &fsm_stat;

    case UCIS_CVGBINSCOPE:
    case UCIS_COVERGROUP:
    case UCIS_COVERINSTANCE:
    case UCIS_COVERPOINT:
    case UCIS_CROSS:
        return &functional_stat;

    case UCIS_ASSERT:
        return &assertion_stat;

    case UCIS_COVER:
        return &cover_stat;

    default:
        return &other_stat;
    }
}

static void push_scope(ucisT db, ucisScopeT scope)
{
    int parent_disabled = 0;
    int current_disabled = 0;
    ucisScopeTypeT type;

    if (scope_depth > 0)
        parent_disabled = disabled_stack[scope_depth - 1];

    type = ucis_GetScopeType(db, scope);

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

static void process_coveritem(
    ucisT db,
    ucisScopeT scope,
    int cover_index
)
{
    char *name = NULL;
    ucisCoverDataT cover_data = {0};
    ucisSourceInfoT source_info = {0};
    ucisScopeTypeT type;
    cov_stat_t *stat;
    int unreachable = 0;

    type = ucis_GetScopeType(db, scope);
    stat = select_stat(type);

    if (current_scope_disabled()) {
        stat->disabled++;
        return;
    }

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

    if ((type == UCIS_COVBLOCK) || (type == UCIS_EXPR)) {
        unreachable =
            ucis_GetInternalIntProperty(
                db,
                scope,
                cover_index,
                UCIS_INT_IS_UNREACHABLE
            );
    }

    if (unreachable) {
        stat->unreachable++;
        return;
    }

    if (ucis_GetCoverData(
            db,
            scope,
            cover_index,
            &name,
            &cover_data,
            &source_info
        ) != 0) {
        return;
    }

    stat->eligible++;

    if (cover_data.data.int32 > 0)
        stat->covered++;
}

static ucisCBReturnT coverage_callback(
    void *userdata,
    ucisCBDataT *cbdata
)
{
    (void)userdata;

    switch (cbdata->reason) {
    case UCIS_REASON_DU:
    case UCIS_REASON_SCOPE:
        push_scope(cbdata->db, cbdata->obj);
        break;

    case UCIS_REASON_ENDSCOPE:
        pop_scope();
        break;

    case UCIS_REASON_CVBIN:
        process_coveritem(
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

static void print_stat(const char *name, const cov_stat_t *stat)
{
    double percent = 100.0;

    if (stat->eligible != 0) {
        percent =
            (100.0 * (double)stat->covered) /
            (double)stat->eligible;
    }

    printf(
        "%-12s ELIGIBLE=%llu COVERED=%llu "
        "UNCOVERED=%llu UNREACHABLE=%llu "
        "DISABLED=%llu PERCENT=%.2f\n",
        name,
        stat->eligible,
        stat->covered,
        stat->eligible - stat->covered,
        stat->unreachable,
        stat->disabled,
        percent
    );
}

int main(int argc, char **argv)
{
    ucisT db;

    if (argc != 2) {
        fprintf(
            stderr,
            "Usage: %s <coverage.ucd>\n",
            argv[0]
        );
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

    ucis_CallBack(db, NULL, coverage_callback, NULL);

    printf("UCIS_COVERAGE_SUMMARY\n");
    printf("=====================\n");

    print_stat("COVBLOCK",   &block_stat);
    print_stat("EXPRESSION", &expr_stat);
    print_stat("TOGGLE",     &toggle_stat);
    print_stat("FSM",        &fsm_stat);
    print_stat("FUNCTIONAL", &functional_stat);
    print_stat("ASSERTION",  &assertion_stat);
    print_stat("COVER",      &cover_stat);
    print_stat("OTHER",      &other_stat);

    if (ucis_Close(db) != 0) {
        fprintf(stderr, "ERROR: failed to close UCIS database\n");
        return 3;
    }

    return 0;
}
