// Define FSM states as an enumerated type
typedef enum logic [1:0] {IDLE,    // Idle state: waiting for selection
                          SETUP,   // Setup state: preparing access
                          ACCESS,  // Access state: performing transaction
                          ERROR} state; // Error state: indicates a fault

module fsm(
    input logic pclk,        // Clock input
    input logic presetn,     // Active-high reset
    input logic psel,        // Select signal (Slave selected)
    input logic penable_in,  // Input enable signal (Master enable signal)
    input logic pready,      // Ready signal from slave
    input logic pslverr_in,  // Slave error input
    output logic penable_out,// Output enable signal
    output logic pslverr_out // Output error signal
);

    state current_state;     // Holds the current FSM state
    state next_state;        // Holds the next FSM state

    // State update logic (synchronous with clock)
    // Uses negative edge of clock for state transitions
    always @(negedge pclk)
    begin
        if(presetn)
        begin
            current_state <= IDLE; // Reset FSM to IDLE
            next_state    <= IDLE;
        end
        else
            current_state <= next_state; // Update current state
    end
    
    // Next-state logic (evaluated on positive edge of clock)
    always @(posedge pclk)
    begin
        if(!presetn) 
        begin
            case(current_state)
                IDLE  : next_state <= (psel)? SETUP : IDLE;
                SETUP : next_state <= (pslverr_in)? ERROR : ((penable_in)? ACCESS : SETUP);  
                ACCESS: next_state <= (pready)? ((psel)? SETUP : IDLE) : ACCESS;
                ERROR : next_state <= IDLE;
            endcase
        end
    end

    // Output logic (combinational, depends on current state)
    always @(*)
    begin
        if(presetn) // During reset, clear outputs
        begin
            penable_out <= 1'b0;
            pslverr_out <= 1'b0;
        end
        else
        begin
            case(current_state)
                IDLE  : begin
                      penable_out <= 1'b0; // No enable in idle
                      pslverr_out <= 1'b0; // No error in idle
                end
                SETUP : begin
                      penable_out <= penable_in; // Pass through enable input
                      pslverr_out <= pslverr_in; // Pass through error input
                end
                ACCESS: begin
                      penable_out <= 1'b0; // Disable during access
                      pslverr_out <= 1'b0; // No error during access
                end
                ERROR : begin
                      penable_out <= 1'b0; // Disable outputs in error
                      pslverr_out <= 1'b1; // Assert error flag
                end
            endcase
        end
    end
endmodule
