
module address_chk (

    input  logic [$clog2(MEM_SIZE)-1:0] paddr_in,
    output logic [$clog2(MEM_SIZE)-1:0] paddr_out,
    output logic                             pslverr,
    output logic                             addr_chk   
);
    assign pslverr   = ~addr_chk;
    assign paddr_out = paddr_in;
    assign addr_chk  = paddr_in >= R_W_BOUNDARY_LOW_ADDR && paddr_in <= R_W_BOUNDARY_HIGH_ADDR;

endmodule