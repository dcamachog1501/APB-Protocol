`include "fsm.sv"
`include "address_chk.sv"
`include "mem_module.sv"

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
      paddr  = '0;
      pstrb  = '0;
      pwdata = '0;
      pwrite = '0;
      prdata = '0;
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
  
function void print();
    string tx_type;
    if (pwrite)
      tx_type = "[WRITE]";
    else
      tx_type = "[READ ]";

    $display("==============================================");
    $display($sformatf("  Transaction Dump %s @ %0t ns", tx_type, $time));
    $display("==============================================");
    $display($sformatf(">> PADDR   : 0x%0h", paddr));
    $display($sformatf(">> PSTRB   : %0b",   pstrb));
    $display($sformatf(">> PWRITE  : %0b",   pwrite));
    $display($sformatf(">> PWDATA  : 0x%0h", pwdata));
    $display($sformatf(">> PRDATA  : 0x%0h", prdata));
  $display("----------------------------------------------\n");
endfunction


endclass

module tb;
  
  	logic                            pclk;
	logic                         presetn;
	logic [$clog2(MEM_SIZE)-1:0] paddress;
	logic                            psel;
	logic                         penable;
	logic                          pwrite;
	logic [DATA_LANE_SIZE-1:0]     pwdata;
	logic [(DATA_LANE_SIZE/8)-1:0] pstrb ;
	logic [DATA_LANE_SIZE-1:0]     prdata;
	logic                          pready;
	logic                         pslverr;
  
  	apb_slave dut (.pclk(pclk),
				   .presetn(presetn),
				   .paddress(paddress),
				   .psel(psel),
	   			   .penable(penable),
				   .pwrite(pwrite),
				   .pwdata(pwdata),
				   .pstrb(pstrb),
				   .prdata(prdata),
				   .pready(pready),
				   .pslverr(pslverr));
  
  
  initial begin
    pclk =    0;
    forever #5 pclk = ~pclk;
  end
  
  initial
  begin
    Transaction t = new();
    
	presetn  = '0;
	paddress = '0;
	psel     = '0;
	penable  = '0;
	pwrite   = '0;
	pwdata   = '0;
	pstrb    = '0;
    
    #20
    presetn = '1;
    repeat(25)
    begin
    	drive_trans(t);
    end
    #100;
    $finish();
  end
  
  initial
  begin
    $dumpfile("dump.vcd"); 
    $dumpvars;
  end
  
  task drive_trans(Transaction t);
    $display($sformatf("%0t At IDLE\n",$time()));
    psel    = '1;
   
    @(posedge pclk);
    @(negedge pclk);
    $display($sformatf("%0t At SETUP\n",$time()));
    t.randomize();
    $display("Transaction to send: ");
    t.print();
    
    paddress = t.paddr;
	pstrb    = t.pstrb;
	pwrite   = t.pwrite;
	pwdata   = t.pwdata;
    psel     = '1;   
    
    if(pwrite)
    begin
      logic [DATA_LANE_SIZE-1:0] strb_mask;
      for(int i = 0; i < (DATA_LANE_SIZE/8); i++)
        strb_mask[8*i+:8] = {8{pstrb[i]}};
      $display($sformatf("Value to Write: %0h\n",pwdata & strb_mask));
    end
    
    @(posedge pclk);
    @(negedge pclk);
    if(pslverr)
    begin
      $display($sformatf("%0t At ERROR\n",$time()));
      return;
    end
    $display($sformatf("%0t At ACCESS\n",$time()));
    penable  = '1;
    psel     = '0;
    wait(pready)
    if(!pwrite)
    begin
      $display($sformatf("Read Value: %0h\n",prdata));
    end
   	@(posedge pclk);
    @(negedge pclk);
    $display($sformatf("%0t Back at IDLE\n",$time()));
    penable  = '0;
    @(posedge pclk);
    @(negedge pclk);
  endtask

  function logic [DATA_LANE_SIZE-1:0] gen_mask;
  endfunction
  
endmodule