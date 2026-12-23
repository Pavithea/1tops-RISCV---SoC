#include <stdio.h>
#include "ucis.h"
#include "ucis_cdns.h"

static int printed = 0;

static ucisCBReturnT probe_callback(void *userdata, ucisCBDataT *cbdata)
{
    char *item_name = NULL;
    ucisCoverDataT data = {0};
    const char *unique_id;
    const char *hier_name;

    (void)userdata;

    if (cbdata->reason != UCIS_REASON_CVBIN || printed >= 12)
        return UCIS_SCAN_CONTINUE;

    if (ucis_GetCoverData(
            cbdata->db,
            cbdata->obj,
            cbdata->coverindex,
            &item_name,
            &data,
            NULL) != 0)
        return UCIS_SCAN_CONTINUE;

    unique_id = ucis_GetStringProperty(
        cbdata->db,
        cbdata->obj,
        cbdata->coverindex,
        UCIS_STR_UNIQUE_ID
    );

    hier_name = ucis_GetStringProperty(
        cbdata->db,
        cbdata->obj,
        -1,
        UCIS_STR_SCOPE_HIER_NAME
    );

    printf(
        "TYPE=%d INDEX=%d COUNT=%d\n"
        "  HIER=%s\n"
        "  ITEM=%s\n"
        "  UNIQUE_ID=%s\n",
        (int)ucis_GetScopeType(cbdata->db, cbdata->obj),
        cbdata->coverindex,
        data.data.int32,
        hier_name ? hier_name : "<null>",
        item_name ? item_name : "<null>",
        unique_id ? unique_id : "<null>"
    );

    printed++;
    return UCIS_SCAN_CONTINUE;
}

int main(int argc, char **argv)
{
    ucisT db;

    if (argc != 2) {
        fprintf(stderr, "Usage: %s <database.ucd>\n", argv[0]);
        return 1;
    }

    db = ucis_Open(argv[1]);
    if (!db) {
        fprintf(stderr, "ERROR: cannot open %s\n", argv[1]);
        return 2;
    }

    ucis_CallBack(db, NULL, probe_callback, NULL);
    ucis_Close(db);
    return 0;
}
