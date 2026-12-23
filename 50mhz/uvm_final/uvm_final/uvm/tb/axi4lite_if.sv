interface axi4lite_if #(
    parameter ADDR_WIDTH = 32,
    parameter DATA_WIDTH = 32
)(
    input logic ACLK,
    input logic ARESETn
);

    // Write Address Channel
    logic                  AWVALID;
    logic                  AWREADY;
    logic [ADDR_WIDTH-1:0] AWADDR;

    // Write Data Channel
    logic                  WVALID;
    logic                  WREADY;
    logic [DATA_WIDTH-1:0] WDATA;
    logic [DATA_WIDTH/8-1:0] WSTRB;

    // Write Response Channel
    logic                  BVALID;
    logic                  BREADY;
    logic [1:0]            BRESP;

    // Read Address Channel
    logic                  ARVALID;
    logic                  ARREADY;
    logic [ADDR_WIDTH-1:0] ARADDR;

    // Read Data Channel
    logic                  RVALID;
    logic                  RREADY;
    logic [DATA_WIDTH-1:0] RDATA;
    logic [1:0]            RRESP;

    // UVM Master connection
    modport MASTER (
        input  ACLK, ARESETn,
        input  AWREADY, WREADY, BVALID, BRESP,
               ARREADY, RVALID, RDATA, RRESP,
        output AWVALID, AWADDR,
               WVALID, WDATA, WSTRB,
               BREADY,
               ARVALID, ARADDR,
               RREADY
    );

    // DUT Slave connection
    modport SLAVE (
        input  ACLK, ARESETn,
        input  AWVALID, AWADDR,
               WVALID, WDATA, WSTRB,
               BREADY,
               ARVALID, ARADDR,
               RREADY,
        output AWREADY, WREADY,
               BVALID, BRESP,
               ARREADY,
               RVALID, RDATA, RRESP
    );

endinterface
