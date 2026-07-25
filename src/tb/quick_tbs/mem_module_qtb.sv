class Transaction;

    // Randomizable transaction fields
    rand  logic [$clog2(MEM_SIZE)-1:0]       paddr;   // address
    rand  logic [(DATA_LANE_SIZE/8)-1:0]     pstrb;   // byte strobe
    rand  logic [DATA_LANE_SIZE-1:0]         pwdata;  // write data
    rand  logic                              pwrite;  // write/read flag
          logic [DATA_LANE_SIZE-1:0]         prdata;  // read data (captured)

    // Constraint: if read, force pwdata to zero
    constraint pwdata_const { if (!pwrite) pwdata == {DATA_LANE_SIZE{1'b0}};}
  
    // Constructor: initialize fields
    function new();
      paddr  = {MEM_SIZE{1'b0}};
      pstrb  = {DATA_LANE_SIZE{1'b0}};
      pwdata = {DATA_LANE_SIZE{1'b0}};
      pwrite = 1'b0;
      prdata = {DATA_LANE_SIZE{1'b0}};
    endfunction
  
    // Copy method: duplicate transaction contents
    function Transaction copy();
      Transaction new_trans = new();
      new_trans.paddr  = this.paddr;
      new_trans.pstrb  = this.pstrb;
      new_trans.pwdata = this.pwdata;
      new_trans.pwrite = this.pwrite;
      new_trans.prdata = this.prdata;
      return new_trans;
    endfunction

endclass


class Predictor;
  
  // Internal memory model for expected values
  logic [MEM_SIZE-1:0][DATA_LANE_SIZE-1:0] mem;
  logic [$clog2(MEM_SIZE):0]               data_lane_idx;
  logic [$clog2(DATA_LANE_SIZE)-1:0]       strb_mask;
  logic [(DATA_LANE_SIZE/8):0]             byte_idx;

  // Constructor: clear memory contents
  function new();
    for(int i = 0; i < MEM_SIZE; i++)
      mem = {(MEM_SIZE*DATA_LANE_SIZE){1'b0}};
  endfunction
  
  // Generate byte mask from strobe bits
  function logic [DATA_LANE_SIZE-1:0] gen_mask(logic [(DATA_LANE_SIZE/8)-1:0] pstrb);
    logic [DATA_LANE_SIZE-1:0] strb_mask;
    for(int i = 0; i < (DATA_LANE_SIZE/8); i++)
      strb_mask[8*i+:8] = {8{pstrb[i]}};
    return strb_mask;
  endfunction
  
  // Predict expected memory behavior and compare with DUT
  function void predict(Transaction trans);
    if(trans.pwrite) begin
      logic [DATA_LANE_SIZE-1:0] strb_mask = gen_mask(trans.pstrb);
      mem[trans.paddr] = trans.pwdata & strb_mask; // update memory
      $display($sformatf("%0t ns [Predictor] WR Operation: paddr -> 0x%0h pwdata -> 0x%0h\n",
                         $time(), trans.paddr, trans.pwdata & strb_mask));
    end
    else begin
      logic [DATA_LANE_SIZE-1:0] exp_value = mem[trans.paddr]; 
      if(exp_value == trans.prdata)
        $display($sformatf("%0t ns [Predictor] RD Operation: PASS paddr -> 0x%0h prdata -> 0x%0h\n",
                           $time(), trans.paddr, trans.prdata));
      else
        $fatal(2,$sformatf("%0t ns [Predictor] RD Operation: FAIL paddr -> 0x%0h Actual prdata -> %0h Expected prdata -> %0h\n",
                           $time(), trans.paddr, trans.prdata, exp_value)); 
    end
  endfunction
endclass 


module tb;

    // DUT interface signals
    logic [$clog2(MEM_SIZE)-1:0]       paddr;
    logic [(DATA_LANE_SIZE/8)-1:0]     pstrb;
    logic [DATA_LANE_SIZE-1:0]         pwdata;
    logic                              mem_en;
    logic                              pwrite;
    logic                              pclk;
    logic                              presetn;
    logic                              pready;
    logic [DATA_LANE_SIZE-1:0]         prdata;
  
    // Transaction objects
    Transaction past_trans, current_trans;
    Predictor   predictor;

    // DUT instantiation
    mem_module dut (.paddr(paddr),
                    .pstrb(pstrb),
                    .pwdata(pwdata),
                    .mem_en(mem_en),
                    .pwrite(pwrite),
                    .pclk(pclk),
                    .presetn(presetn),
                    .pready(pready),
                    .prdata(prdata));

    // Initialize signals and predictor
    initial begin
        paddr     = {MEM_SIZE{1'b0}};
        pstrb     = {DATA_LANE_SIZE{1'b0}};
        pwdata    = {DATA_LANE_SIZE{1'b0}};
        mem_en    = 0;
        pwrite    = 0;
        presetn   = 0;
        predictor = new();
    end

    // Clock generation
    initial begin
      pclk = 0;
      forever #5 pclk = ~pclk;
    end

    // Main stimulus process
    initial begin
      #20;
      presetn = 1; // release reset
      #10
      current_trans = new();
      @(posedge pclk);
      mem_en = 1'b1;
      for(int i = 0; i < 25; i++) begin
        wait(!pready); // wait until DUT not ready
        current_trans = new();
        current_trans.randomize(); // randomize transaction
        paddr  = current_trans.paddr;
        pstrb  = current_trans.pstrb;
        pwdata = current_trans.pwdata;
        pwrite = current_trans.pwrite;
        wait(pready); // wait until DUT ready
        @(posedge pclk);
        if(!pwrite)
          current_trans.prdata = prdata; // capture read data
        past_trans = current_trans.copy(); // save transaction
        predictor.predict(past_trans);    // check against predictor
      end
      #200;
      $finish();
    end
  
    // Dump waveform for analysis
    initial begin
      $dumpfile("dump.vcd"); 
      $dumpvars;
    end

endmodule
