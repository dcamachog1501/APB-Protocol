import config_pkg::*;

module mem_module(
  input  logic [$clog2(MEM_SIZE)-1:0]       paddr,      // memory address
  input  logic [(DATA_LANE_SIZE/8)-1:0]     pstrb,      // byte strobe mask
  input  logic [DATA_LANE_SIZE-1:0]         pwdata,     // write data
  input  logic                              mem_en,     // memory enable
  input  logic                              pwrite,     // write enable
  input  logic                              pclk,       // clock
  input  logic                              presetn,    // active-low reset
  output logic                              pready,     // ready handshake
  output logic [DATA_LANE_SIZE-1:0]         prdata      // read data
);

    bit [MEM_SIZE-1:0][DATA_LANE_SIZE-1:0]      mem;       // memory array
    bit [DATA_LANE_SIZE-1:0]                    strb_mask; // byte mask applied to writes
    bit [(DATA_LANE_SIZE/8):0]                  byte_idx;  // loop index for mask generation
    bit                                         processing; // indicates ongoing transaction
    bit [$clog2(MEM_RD_CYCLE_DELAY):0]        rd_cycle_cnt; // read latency counter
    bit [$clog2(MEM_WR_CYCLE_DELAY):0]        wr_cycle_cnt; // write latency counter

    // Generate byte mask based on pstrb
    always @(posedge pclk)
    begin
    if(!presetn)
    begin
        strb_mask <= {DATA_LANE_SIZE{1'b1}}; // default mask after reset
    end
    else
    begin
        for(byte_idx = 0; byte_idx<(DATA_LANE_SIZE/8); byte_idx++)
        begin
            strb_mask[8*byte_idx+:8] <= {8{pstrb[byte_idx]}}; // replicate strobe bit per byte
        end
    end
    end

    // Control handshake
    always @(negedge pclk)
    begin
        if(!presetn)
        begin
            pready       <= 1'b0; // reset handshake
            processing   <= 1'b0; // reset transaction flag
        end
        else if (mem_en)
        begin
            if(processing)
            begin
                if(wr_cycle_cnt == MEM_WR_CYCLE_DELAY || rd_cycle_cnt == MEM_RD_CYCLE_DELAY) // latency reached
                begin
                    pready <= 1'b1; // signal ready
                end
            end
            else
            begin
                pready <= 1'b0; // default low when idle
            end
        end
    end

    // latency counters
    always @(posedge pclk)
    begin
        if(!presetn)
        begin
            rd_cycle_cnt <=  '0;  // clear read counter
            wr_cycle_cnt <=  '0;  // clear write counter
        end
        else if (mem_en)
        begin
            if(!processing & !pready)
            begin
                processing <= 1'b1; // start transaction
                if(pwrite)
                begin
                    wr_cycle_cnt <= wr_cycle_cnt + 1; // increment write counter
                end
                else
                begin
                    rd_cycle_cnt <= rd_cycle_cnt + 1; // increment read counter
                end
            end
            else if(processing)
            begin
                if(pwrite)
                begin
                    if(wr_cycle_cnt == MEM_WR_CYCLE_DELAY) // write latency reached
                    begin
                        wr_cycle_cnt <=  '0;  // reset counter
                        processing   <=  '0; // clear transaction
                    end
                    else
                    begin
                        wr_cycle_cnt <= wr_cycle_cnt + 1; // keep counting
                    end
                end
                else
                begin
                    if(rd_cycle_cnt == MEM_RD_CYCLE_DELAY) // read latency reached
                    begin
                        rd_cycle_cnt <=  '0;  // reset counter
                        processing   <=  '0; // clear transaction
                    end
                    else
                    begin
                        rd_cycle_cnt <= rd_cycle_cnt + 1; // keep counting
                    end
                end
            end
            else
            begin
                rd_cycle_cnt <=  '0;  // reset counter
                wr_cycle_cnt <=  '0;  // reset counter
                processing   <=  '0; // clear transaction
            end
        end
    end

    // Perform actual memory read/write
    always @(negedge pclk)
    begin
        if(!presetn)
        begin
            prdata <= {DATA_LANE_SIZE{1'b0}}; // clear read data on reset
        end
        else if(mem_en)
        begin
            if(pwrite)
            begin
                if(wr_cycle_cnt == MEM_WR_CYCLE_DELAY) // commit write
                begin
                    mem[paddr] <= pwdata & strb_mask; // apply mask to write data
                end
            end
            else
            begin
                if(rd_cycle_cnt == MEM_RD_CYCLE_DELAY) // commit read
                begin
                    prdata <= mem[paddr]; // capture read data
                end
            end
        end
    end
endmodule
