// ============================================================================
// Testbench Name: tb_crc8_parallel
// Target Module : crc8_parallel
// Description   : Self-checking testbench for parallel CRC-8 (Poly: 0x07)
// ============================================================================
`timescale 1ns / 1ps

module tb_crc8_parallel;

    // -------------------------------------------------------------------------
    // Parameters & Signals
    // -------------------------------------------------------------------------
    parameter CLK_PERIOD = 10; // 100 MHz clock (10 ns period)

    reg        clk;
    reg        rst_n;
    reg        init;
    reg        data_valid;
    reg  [7:0] data_in;
    wire [7:0] crc_out;

    // Test tracking counters
    integer pass_count = 0;
    integer fail_count = 0;

    // -------------------------------------------------------------------------
    // DUT Instantiation
    // -------------------------------------------------------------------------
    crc8_parallel #(
        .POLYNOMIAL(8'h07),
        .INIT_VALUE(8'h00)
    ) dut (
        .clk        (clk),
        .rst_n      (rst_n),
        .init       (init),
        .data_valid (data_valid),
        .data_in    (data_in),
        .crc_out    (crc_out)
    );

    // -------------------------------------------------------------------------
    // Clock Generation (100 MHz)
    // -------------------------------------------------------------------------
    initial begin
        clk = 0;
        forever #(CLK_PERIOD / 2) clk = ~clk;
    end

    // -------------------------------------------------------------------------
    // Helper Tasks
    // -------------------------------------------------------------------------

    // Task to apply asynchronous reset
    task apply_reset;
        begin
            rst_n      <= 1'b0;
            init       <= 1'b0;
            data_valid <= 1'b0;
            data_in    <= 8'h00;
            #(CLK_PERIOD * 2);
            rst_n      <= 1'b1;
            #(CLK_PERIOD);
        end
    endtask

    // Task to pulse synchronous init
    task pulse_init;
        begin
            @(posedge clk);
            init <= 1'b1;
            @(posedge clk);
            init <= 1'b0;
        end
    endtask

    // Task to stream one byte into the CRC module
    task send_byte;
        input [7:0] byte_to_send;
        begin
            @(posedge clk);
            data_valid <= 1'b1;
            data_in    <= byte_to_send;
        end
    endtask

    // Task to complete transmission (set valid low)
    task stop_stream;
        begin
            @(posedge clk);
            data_valid <= 1'b0;
            data_in    <= 8'h00;
        end
    endtask

    // Task to verify and print results
    task check_crc;
        input [7:0]        expected;
        input [8*32-1:0]   test_name;
        begin
            #1; // Sample shortly after the clock edge
            if (crc_out === expected) begin
                $display("  [PASS] %0s | Expected: 0x%02X, Actual: 0x%02X", test_name, expected, crc_out);
                pass_count = pass_count + 1;
            end else begin
                $display("  [FAIL] %0s | Expected: 0x%02X, Actual: 0x%02X", test_name, expected, crc_out);
                fail_count = fail_count + 1;
            end
        end
    endtask

    // -------------------------------------------------------------------------
    // Test Sequence
    // -------------------------------------------------------------------------
    initial begin
        // Waveform generation for GTKWave / ModelSim
        $dumpfile("crc8_waveform.vcd");
        $dumpvars(0, tb_crc8_parallel);

        $display("\n========================================================");
        $display("       Starting CRC-8 Parallel Module Verification      ");
        $display("========================================================");

        // ---------------------------------------------------------------------
        // Test 1: Reset Check
        // ---------------------------------------------------------------------
        $display("\n--- Test 1: Power-on Reset Check ---");
        apply_reset();
        check_crc(8'h00, "Reset Output Value");

        // ---------------------------------------------------------------------
        // Test 2: Single Byte Test 1 (Data = 0x01)
        // ---------------------------------------------------------------------
        $display("\n--- Test 2: Single Byte 0x01 ---");
        pulse_init();
        send_byte(8'h01);
        stop_stream();
        check_crc(8'h07, "CRC of Byte 0x01");

        // ---------------------------------------------------------------------
        // Test 3: Single Byte Test 2 (Data = 0x02)
        // ---------------------------------------------------------------------
        $display("\n--- Test 3: Single Byte 0x02 ---");
        pulse_init();
        send_byte(8'h02);
        stop_stream();
        check_crc(8'h0E, "CRC of Byte 0x02");

        // ---------------------------------------------------------------------
        // Test 4: Single Byte Test 3 (Data = 0xA5)
        // ---------------------------------------------------------------------
        $display("\n--- Test 4: Single Byte 0xA5 ---");
        pulse_init();
        send_byte(8'hA5);
        stop_stream();
        check_crc(8'h72, "CRC of Byte 0xA5");

        // ---------------------------------------------------------------------
        // Test 5: Clock Enable / Idle Gating Test
        // ---------------------------------------------------------------------
        $display("\n--- Test 5: Data Valid Gating (Bus Idle) ---");
        // Maintain data_valid = 0 for 3 clock cycles; CRC must not change
        repeat (3) @(posedge clk);
        check_crc(8'h72, "CRC Unchanged on Idle Cycles");

        // ---------------------------------------------------------------------
        // Test 6: Receiver Packet Loopback (Zero Remainder Check)
        // In CRC arithmetic, feeding [Payload + CRC] must yield 0x00 at the receiver!
        // ---------------------------------------------------------------------
        $display("\n--- Test 6: Receiver Loopback Verification ---");
        pulse_init();
        $display("  Feeding Payload: 0xA5 ...");
        send_byte(8'hA5); // Computes 0x72
        $display("  Appending Calculated Checksum: 0x72 ...");
        send_byte(8'h72); // Feed its own CRC as the next byte
        stop_stream();
        check_crc(8'h00, "Loopback Remainder == 0x00");

        // ---------------------------------------------------------------------
        // Test 7: Multi-Byte Stream (Continuous Processing)
        // ---------------------------------------------------------------------
        $display("\n--- Test 7: Multi-Byte Stream ---");
        pulse_init();
        send_byte(8'h11);
        send_byte(8'h22);
        send_byte(8'h33);
        stop_stream();
        $display("  CRC after 3-byte stream: 0x%02X", crc_out);

        // ---------------------------------------------------------------------
        // Final Summary
        // ---------------------------------------------------------------------
        #(CLK_PERIOD * 2);
        $display("\n========================================================");
        $display("                   TEST RESULTS SUMMARY                 ");
        $display("========================================================");
        $display("  Total Tests Passed: %0d", pass_count);
        $display("  Total Tests Failed: %0d", fail_count);
        if (fail_count == 0) begin
            $display("  STATUS: >> ALL TESTS PASSED SUCCESSFULLY! <<");
        end else begin
            $display("  STATUS: >> SOME TESTS FAILED! <<");
        end
        $display("========================================================\n");

        $finish;
    end

endmodule