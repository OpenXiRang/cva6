`timescale 1ns/1ps
module tb_smoke;
  import ariane_pkg::*;

  localparam config_pkg::cva6_cfg_t CVA6Cfg = build_config_pkg::build_config(
      cva6_config_pkg::cva6_cfg
  );

  typedef struct packed {
    logic [CVA6Cfg.AxiIdWidth-1:0]   id;
    logic [CVA6Cfg.AxiAddrWidth-1:0] addr;
    axi_pkg::len_t                   len;
    axi_pkg::size_t                  size;
    axi_pkg::burst_t                 burst;
    logic                            lock;
    axi_pkg::cache_t                 cache;
    axi_pkg::prot_t                  prot;
    axi_pkg::qos_t                   qos;
    axi_pkg::region_t                region;
    logic [CVA6Cfg.AxiUserWidth-1:0] user;
  } axi_ar_chan_t;

  typedef struct packed {
    logic [CVA6Cfg.AxiIdWidth-1:0]   id;
    logic [CVA6Cfg.AxiAddrWidth-1:0] addr;
    axi_pkg::len_t                   len;
    axi_pkg::size_t                  size;
    axi_pkg::burst_t                 burst;
    logic                            lock;
    axi_pkg::cache_t                 cache;
    axi_pkg::prot_t                  prot;
    axi_pkg::qos_t                   qos;
    axi_pkg::region_t                region;
    axi_pkg::atop_t                  atop;
    logic [CVA6Cfg.AxiUserWidth-1:0] user;
  } axi_aw_chan_t;

  typedef struct packed {
    logic [CVA6Cfg.AxiDataWidth-1:0]     data;
    logic [(CVA6Cfg.AxiDataWidth/8)-1:0] strb;
    logic                                last;
    logic [CVA6Cfg.AxiUserWidth-1:0]     user;
  } axi_w_chan_t;

  typedef struct packed {
    logic [CVA6Cfg.AxiIdWidth-1:0]   id;
    axi_pkg::resp_t                  resp;
    logic [CVA6Cfg.AxiUserWidth-1:0] user;
  } b_chan_t;

  typedef struct packed {
    logic [CVA6Cfg.AxiIdWidth-1:0]   id;
    logic [CVA6Cfg.AxiDataWidth-1:0] data;
    axi_pkg::resp_t                  resp;
    logic                            last;
    logic [CVA6Cfg.AxiUserWidth-1:0] user;
  } r_chan_t;

  typedef struct packed {
    axi_aw_chan_t aw;
    logic         aw_valid;
    axi_w_chan_t  w;
    logic         w_valid;
    logic         b_ready;
    axi_ar_chan_t ar;
    logic         ar_valid;
    logic         r_ready;
  } noc_req_t;

  typedef struct packed {
    logic    aw_ready;
    logic    ar_ready;
    logic    w_ready;
    logic    b_valid;
    b_chan_t b;
    logic    r_valid;
    r_chan_t r;
  } noc_resp_t;

  logic clk = 1'b0;
  always #5 clk = ~clk;

  logic rst_n = 1'b0;
  noc_req_t  noc_req;
  noc_resp_t noc_resp;

  cva6 #(
    .CVA6Cfg(CVA6Cfg)
  ) dut (
    .clk_i        (clk),
    .rst_ni       (rst_n),
    .boot_addr_i  (64'h0000_0000_8000_0000),
    .hart_id_i    (64'd0),
    .irq_i        (2'b00),
    .ipi_i        (1'b0),
    .time_irq_i   (1'b0),
    .debug_req_i  (1'b0),
    .rvfi_probes_o(),
    .cvxif_req_o  (),
    .cvxif_resp_i ('0),
    .noc_req_o    (noc_req),
    .noc_resp_i   (noc_resp)
  );

  // Simple 64-bit AXI4 memory responder
  logic [63:0] rom [0:7];
  initial begin
    // 0x80000000: addi x1, x0, 42 (0x02a00093) | 0x80000004: addi x2, x1, 1 (0x00108113)
    rom[0] = 64'h00108113_02a00093;
    // 0x80000008: lui x3, 0x10000 (0x100001b7) | 0x8000000c: sw x2, 0(x3) (0x0021a023)
    rom[1] = 64'h0021a023_100001b7;
    // 0x80000010: jal x0, 0 (0x0000006f) | nop
    rom[2] = 64'h00000013_0000006f;
    rom[3] = 64'h00000013_00000013;
    rom[4] = 64'h00000013_00000013;
    rom[5] = 64'h00000013_00000013;
    rom[6] = 64'h00000013_00000013;
    rom[7] = 64'h00000013_00000013;
  end

  logic        rd_active;
  logic [CVA6Cfg.AxiIdWidth-1:0]   rd_id;
  logic [CVA6Cfg.AxiAddrWidth-1:0] rd_addr;
  logic [7:0]  rd_rem;
  logic        wr_b_pend;
  logic [CVA6Cfg.AxiIdWidth-1:0]   wr_id;
  logic        saw_fetch;
  logic        saw_store;
  logic [63:0] store_addr;
  logic [63:0] store_data;

  always_comb begin
    noc_resp = '0;
    noc_resp.aw_ready = 1'b1;
    noc_resp.w_ready  = 1'b1;
    noc_resp.ar_ready = !rd_active;
    noc_resp.b_valid  = wr_b_pend;
    noc_resp.b.id     = wr_id;
    noc_resp.b.resp   = axi_pkg::RESP_OKAY;
    noc_resp.r_valid  = rd_active;
    noc_resp.r.id     = rd_id;
    noc_resp.r.last   = (rd_rem == 8'd0);
    noc_resp.r.resp   = axi_pkg::RESP_OKAY;
    if (rd_addr >= 64'h0000_0000_8000_0000 && rd_addr < 64'h0000_0000_8000_0040)
      noc_resp.r.data = rom[rd_addr[5:3]];
    else
      noc_resp.r.data = 64'h00000013_00000013;
  end

  always_ff @(posedge clk) begin
    if (!rst_n) begin
      rd_active  <= 1'b0;
      rd_id      <= '0;
      rd_addr    <= '0;
      rd_rem     <= 8'd0;
      wr_b_pend  <= 1'b0;
      wr_id      <= '0;
      saw_fetch  <= 1'b0;
      saw_store  <= 1'b0;
      store_addr <= '0;
      store_data <= '0;
    end else begin
      if (noc_req.ar_valid && !rd_active) begin
        rd_active <= 1'b1;
        rd_id     <= noc_req.ar.id;
        rd_addr   <= noc_req.ar.addr;
        rd_rem    <= noc_req.ar.len;
        if (noc_req.ar.addr == 64'h0000_0000_8000_0000)
          saw_fetch <= 1'b1;
      end else if (rd_active && noc_req.r_ready) begin
        if (rd_rem == 8'd0) begin
          rd_active <= 1'b0;
        end else begin
          rd_rem  <= rd_rem - 8'd1;
          rd_addr <= rd_addr + 64'd8;
        end
      end

      if (noc_req.aw_valid) begin
        wr_id      <= noc_req.aw.id;
        store_addr <= noc_req.aw.addr;
      end
      if (noc_req.w_valid) begin
        store_data <= noc_req.w.data;
        if (noc_req.w.last) begin
          wr_b_pend <= 1'b1;
          saw_store <= 1'b1;
        end
      end else if (wr_b_pend && noc_req.b_ready) begin
        wr_b_pend <= 1'b0;
      end
    end
  end

  initial begin
    repeat (10) @(posedge clk);
    rst_n = 1'b1;
    repeat (600) @(posedge clk) begin
      if (saw_fetch && saw_store && !wr_b_pend) begin
        if (store_addr == 64'h0000_0000_1000_0000 && store_data[31:0] == 32'd43) begin
          $display("CVA6_SMOKE_PASS addr=%h data=%0d", store_addr, store_data[31:0]);
          $finish;
        end else begin
          $fatal(1, "FAIL: unexpected store addr=%h data=%h", store_addr, store_data);
        end
      end
    end
    $fatal(1, "FAIL: timeout saw_fetch=%0d saw_store=%0d", saw_fetch, saw_store);
  end
endmodule
