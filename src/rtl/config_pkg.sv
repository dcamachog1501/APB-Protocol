// Define FSM states as an enumerated type
typedef enum logic [1:0] {IDLE,    // Idle state: waiting for selection
                          SETUP,   // Setup state: preparing access
                          ACCESS,  // Access state: performing transaction
                          ERROR} state; // Error state: indicates a fault

package config_pkg;
    parameter bit [7:0] MEM_SIZE                                = 128; 
    parameter bit [$clog2(MEM_SIZE)-1:0] R_W_BOUNDARY_LOW_ADDR  = 8;
    parameter bit [$clog2(MEM_SIZE)-1:0] R_W_BOUNDARY_HIGH_ADDR = 127;

    parameter int MEM_RD_DELAY                                  = 25;
    parameter int MEM_WR_DELAY                                  = 15;
	parameter int MEM_PREADY_PULSE_WIDTH                        = 1;

    parameter int DATA_LANE_SIZE                                = 32;

endpackage