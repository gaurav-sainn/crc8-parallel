// ============================================================================
// Module Name: crc8_parallel
// Description: Parallel CRC-8 (Polynomial: x^8 + x^2 + x + 1, 0x07)
//              Processes 1 byte (8 bits) per clock cycle.
// ============================================================================
`timescale 1ns / 1ps

module crc8_parallel #(
    parameter [7:0] POLYNOMIAL = 8'h07, // x^8 + x^2 + x + 1
    parameter [7:0] INIT_VALUE = 8'h00  // Initial seed (often 0x00 or 0xFF)
)(
    input  wire       clk,
    input  wire       rst_n,      // Active-low asynchronous reset
    input  wire       init,       // Active-high synchronous clear/seed
    input  wire       data_valid, // High when data_in is valid
    input  wire [7:0] data_in,    // Incoming 8-bit data byte
    output reg  [7:0] crc_out     // Current 8-bit CRC checksum
);

    // Combinatorial function: unrolls 8 serial LFSR shifts into an XOR tree
    function [7:0] next_crc8;
        input [7:0] current_crc;
        input [7:0] byte_in;
        reg   [7:0] c;
        reg         fb;
        integer     i;
        begin
            c = current_crc;
            // Process MSB (bit 7) down to LSB (bit 0)
            for (i = 7; i >= 0; i = i - 1) begin
                fb = c[7] ^ byte_in[i];
                c  = {c[6:0], 1'b0} ^ (fb ? POLYNOMIAL : 8'h00);
            end
            next_crc8 = c;
        end
    endfunction

    // Sequential register update
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            crc_out <= INIT_VALUE;
        end else if (init) begin
            crc_out <= INIT_VALUE;
        end else if (data_valid) begin
            crc_out <= next_crc8(crc_out, data_in);
        end
    end

endmodule