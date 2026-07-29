import config_pkg::*;

module apb_slave(
    input  logic                            pclk,
    input  logic                         presetn,
    input  logic [$clog2(MEM_SIZE)-1:0] paddress,
    input  logic                            psel,
    input  logic                         penable,
    input  logic                          pwrite,
    input  logic [DATA_LANE_SIZE-1:0]     pwdata,
    input  logic [(DATA_LANE_SIZE/8)-1:0] pstrb ,
    output logic [DATA_LANE_SIZE-1:0]     prdata,
    output logic                          pready,
    output logic                         pslverr 
);

    wire                        penable_out;
    wire                        pslverr_out;
    wire                        addr_chk;
    wire [$clog2(MEM_SIZE)-1:0] paddr_out;

    fsm apb_fsm (.pclk(pclk),
                 .presetn(presetn),
                 .psel(psel),
                 .penable_in(penable),
                 .pready(pready),
                 .pslverr_in(pslverr_out),
                 .penable_out(penable_out),
                 .pslverr_out(pslverr));

  address_chk apb_address_chk(.paddr_in(paddress),
                              .paddr_out(paddr_out),
                              .pslverr(pslverr_out),
                              .addr_chk(addr_chk));

    mem_module apb_mem_mod(.paddr(paddr_out),
                           .pstrb(pstrb),
                           .pwdata(pwdata),
                           .mem_en(addr_chk && penable_out),
                           .pwrite(pwrite),
                           .pclk(pclk),
                           .presetn(presetn),
                           .pready(pready),
                           .prdata(prdata));

endmodule