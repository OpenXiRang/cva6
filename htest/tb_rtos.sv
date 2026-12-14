`timescale 1ns/1ps
module tb_rtos;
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
  logic rst_n = 1'b1;

  noc_req_t  noc_req;
  noc_resp_t noc_resp;

  logic [63:0] ram [0:32767]; // 256 KB
  logic [63:0] mtime = 64'd0;
  logic [63:0] mtimecmp = 64'hFFFF_FFFF_FFFF_FFFF;
  wire irq_timer = (mtime >= mtimecmp);

  cva6 #(
    .CVA6Cfg(CVA6Cfg)
  ) dut (
    .clk_i        (clk),
    .rst_ni       (rst_n),
    .boot_addr_i  (64'h0000_0000_8000_0000),
    .hart_id_i    (64'd0),
    .irq_i        (2'b00),
    .ipi_i        (1'b0),
    .time_irq_i   (irq_timer),
    .debug_req_i  (1'b0),
    .rvfi_probes_o(),
    .cvxif_req_o  (),
    .cvxif_resp_i ('0),
    .noc_req_o    (noc_req),
    .noc_resp_i   (noc_resp)
  );

  initial begin
    for (int i = 0; i < 32768; i++) ram[i] = 64'd0;
    $readmemh("rtos.hex", ram);
  end

  logic                            rd_active;
  logic [CVA6Cfg.AxiIdWidth-1:0]   rd_id;
  logic [CVA6Cfg.AxiAddrWidth-1:0] rd_addr;
  axi_pkg::size_t                  rd_size;
  logic [7:0]                      rd_rem;

  logic                            wr_aw_seen;
  logic                            wr_b_pend;
  logic [CVA6Cfg.AxiIdWidth-1:0]   wr_id, wr_b_id;
  logic [CVA6Cfg.AxiAddrWidth-1:0] wr_addr;
  axi_pkg::size_t                  wr_size;

  function automatic logic [63:0] read_mem(input logic [CVA6Cfg.AxiAddrWidth-1:0] addr);
    if (addr >= 64'h0000_0000_8000_0000 && addr < 64'h0000_0000_8004_0000)
      return ram[addr[17:3]];
    else if (addr[63:3] == (64'h0000_0000_0200_BFF8 >> 3))
      return mtime;
    else if (addr[63:3] == (64'h0000_0000_0200_4000 >> 3))
      return mtimecmp;
    else
      return 64'd0;
  endfunction

  always_comb begin
    noc_resp          = '0;
    noc_resp.ar_ready = !rd_active;
    noc_resp.aw_ready = !wr_aw_seen && !wr_b_pend;
    noc_resp.w_ready  = !wr_b_pend && (wr_aw_seen || noc_req.aw_valid);
    noc_resp.b_valid  = wr_b_pend;
    noc_resp.b.id     = wr_b_id;
    noc_resp.b.resp   = axi_pkg::RESP_OKAY;
    noc_resp.r_valid  = rd_active;
    noc_resp.r.id     = rd_id;
    noc_resp.r.last   = (rd_rem == 8'd0);
    noc_resp.r.resp   = axi_pkg::RESP_OKAY;
    noc_resp.r.data   = read_mem(rd_addr);
  end

  always_ff @(posedge clk) begin
    if (!rst_n) begin
      mtime      <= 64'd0;
      mtimecmp   <= 64'hFFFF_FFFF_FFFF_FFFF;
      rd_active  <= 1'b0;
      rd_id      <= '0;
      rd_addr    <= '0;
      rd_size    <= '0;
      rd_rem     <= 8'd0;
      wr_aw_seen <= 1'b0;
      wr_b_pend  <= 1'b0;
      wr_id      <= '0;
      wr_b_id    <= '0;
      wr_addr    <= '0;
      wr_size    <= '0;
    end else begin
      mtime <= mtime + 64'd1;

      if (rd_active) begin
        if (noc_req.r_ready) begin
          if (rd_rem == 8'd0) begin
            rd_active <= 1'b0;
          end else begin
            rd_rem  <= rd_rem - 8'd1;
            rd_addr <= rd_addr + ({{(CVA6Cfg.AxiAddrWidth-8){1'b0}}, 8'd1} << rd_size);
          end
        end
      end else if (noc_req.ar_valid) begin
        rd_active <= 1'b1;
        rd_id     <= noc_req.ar.id;
        rd_addr   <= noc_req.ar.addr;
        rd_size   <= noc_req.ar.size;
        rd_rem    <= noc_req.ar.len;
      end

      if (wr_b_pend) begin
        if (noc_req.b_ready) wr_b_pend <= 1'b0;
      end else begin
        logic [CVA6Cfg.AxiAddrWidth-1:0] cur_addr;
        logic [CVA6Cfg.AxiIdWidth-1:0]   cur_id;
        axi_pkg::size_t                  cur_size;
        cur_addr = wr_aw_seen ? wr_addr : noc_req.aw.addr;
        cur_id   = wr_aw_seen ? wr_id   : noc_req.aw.id;
        cur_size = wr_aw_seen ? wr_size : noc_req.aw.size;

        if (noc_req.aw_valid && noc_resp.aw_ready && !(noc_req.w_valid && noc_resp.w_ready)) begin
          wr_aw_seen <= 1'b1;
          wr_addr    <= noc_req.aw.addr;
          wr_id      <= noc_req.aw.id;
          wr_size    <= noc_req.aw.size;
        end

        if (noc_req.w_valid && noc_resp.w_ready) begin
          if (cur_addr >= 64'h0000_0000_8000_0000 && cur_addr < 64'h0000_0000_8004_0000) begin
            logic [63:0] cur;
            cur = ram[cur_addr[17:3]];
            for (int b = 0; b < 8; b++) begin
              if (noc_req.w.strb[b]) cur[b*8 +: 8] = noc_req.w.data[b*8 +: 8];
            end
            ram[cur_addr[17:3]] <= cur;
          end else if (cur_addr[63:3] == (64'h0000_0000_0200_4000 >> 3)) begin
            for (int b = 0; b < 8; b++) begin
              if (noc_req.w.strb[b]) mtimecmp[b*8 +: 8] <= noc_req.w.data[b*8 +: 8];
            end
          end else if (cur_addr == 64'h0000_0000_1000_0000) begin
            $write("%c", noc_req.w.data[7:0]);
            $fflush();
          end else if (cur_addr == 64'h0000_0000_1000_0008) begin
            $finish;
          end

          if (noc_req.w.last) begin
            wr_b_pend  <= 1'b1;
            wr_b_id    <= cur_id;
            wr_aw_seen <= 1'b0;
          end else begin
            wr_aw_seen <= 1'b1;
            wr_addr    <= cur_addr + ({{(CVA6Cfg.AxiAddrWidth-8){1'b0}}, 8'd1} << cur_size);
            wr_id      <= cur_id;
            wr_size    <= cur_size;
          end
        end
      end
    end
  end

  initial begin
    #1; rst_n = 1'b0;
    repeat (5) @(posedge clk);
    rst_n = 1'b1;
    repeat (400000) @(posedge clk);
    $fatal(1, "CVA6_RTOS_TIMEOUT");
  end
endmodule
