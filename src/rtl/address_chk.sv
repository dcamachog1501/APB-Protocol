import config_pkg::*;

module address_chk #(addr_map_size=MEM_SIZE)(

    input  logic [$clog2(addr_map_size)-1:0] paddr_in,
    output logic [$clog2(addr_map_size)-1:0] paddr_out,
    output logic                             pslverr,
    output logic                             addr_chk   
);
    assign pslverr   = ~addr_chk;
    assign paddr_out = paddr_in;
    assign addr_chk  = paddr_in >= R_W_BOUNDARY_LOW_ADDR && paddr_in <= R_W_BOUNDARY_HIGH_ADDR;

endmodule