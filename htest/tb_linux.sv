`timescale 1ns/1ps
module tb_linux (
  input  logic        clk_i,
  input  logic        rst_ni,
  output logic [63:0] pc_o
);
  import ariane_pkg::*;

  localparam config_pkg::cva6_cfg_t CVA6Cfg = build_config_pkg::build_config(
      cva6_config_pkg::cva6_cfg
  );

  import "DPI-C" function longint unsigned dpi_ram_read64(input longint unsigned addr);
  import "DPI-C" function void dpi_ram_write64(input longint unsigned addr, input longint unsigned data, input byte unsigned strb);
  import "DPI-C" function void dpi_uart_tx(input byte unsigned ch);
  import "DPI-C" function void dpi_sim_exit(input int code);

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

  noc_req_t  noc_req;
  noc_resp_t noc_resp;

  logic [63:0] mtime;
  logic [63:0] mtimecmp;
  logic [7:0]  uart_lcr;
  wire irq_timer = (mtime >= mtimecmp);

  cva6 #(
    .CVA6Cfg(CVA6Cfg)
  ) dut (
    .clk_i        (clk_i),
    .rst_ni       (rst_ni),
    .boot_addr_i  (64'h0000_0000_81FE_0000),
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

  assign pc_o = dut.pc_commit;

  logic                            rd_active;
  logic [CVA6Cfg.AxiIdWidth-1:0]   rd_id;
  logic [CVA6Cfg.AxiAddrWidth-1:0] rd_addr;
  axi_pkg::size_t                  rd_size;
  logic [7:0]                      rd_rem;
  logic                            rd_lock;

  logic                            wr_aw_seen;
  logic                            wr_b_pend;
  logic [CVA6Cfg.AxiIdWidth-1:0]   wr_id, wr_b_id;
  logic [CVA6Cfg.AxiAddrWidth-1:0] wr_addr;
  axi_pkg::size_t                  wr_size;
  axi_pkg::atop_t                  wr_atop;
  logic                            wr_lock;
  logic                            wr_b_exokay;
  logic                            res_valid;
  logic [CVA6Cfg.AxiAddrWidth-1:0] res_addr;

  logic                            atop_r_pend;
  logic [CVA6Cfg.AxiIdWidth-1:0]   atop_r_id;
  logic [63:0]                     atop_r_data;

  function automatic logic [63:0] read_mem(input logic [CVA6Cfg.AxiAddrWidth-1:0] addr);
    if (addr >= 64'h0000_0000_8000_0000 && addr < 64'h0000_0000_8200_0000)
      return dpi_ram_read64({39'd0, addr[24:3], 3'd0});
    else if (addr[63:3] == (64'h0000_0000_0200_BFF8 >> 3))
      return mtime;
    else if (addr[63:3] == (64'h0000_0000_0200_4000 >> 3))
      return mtimecmp;
    else if (addr >= 64'h0000_0000_1000_0000 && addr < 64'h0000_0000_1000_0100)
      return { 16'h0000, 8'h60, 40'd0 };
    else
      return 64'd0;
  endfunction

  function automatic logic [63:0] do_amo64(
    input logic [63:0]    old_v,
    input logic [63:0]    op_v,
    input axi_pkg::atop_t atop
  );
    if (atop == axi_pkg::ATOP_ATOMICSWAP) return op_v;
    case (atop[2:0])
      axi_pkg::ATOP_ADD:  return old_v + op_v;
      axi_pkg::ATOP_CLR:  return old_v & ~op_v;
      axi_pkg::ATOP_EOR:  return old_v ^ op_v;
      axi_pkg::ATOP_SET:  return old_v | op_v;
      axi_pkg::ATOP_SMAX: return ($signed(old_v) > $signed(op_v)) ? old_v : op_v;
      axi_pkg::ATOP_SMIN: return ($signed(old_v) < $signed(op_v)) ? old_v : op_v;
      axi_pkg::ATOP_UMAX: return (old_v > op_v) ? old_v : op_v;
      axi_pkg::ATOP_UMIN: return (old_v < op_v) ? old_v : op_v;
      default:            return op_v;
    endcase
  endfunction

  function automatic logic [31:0] do_amo32(
    input logic [31:0]    old_v,
    input logic [31:0]    op_v,
    input axi_pkg::atop_t atop
  );
    if (atop == axi_pkg::ATOP_ATOMICSWAP) return op_v;
    case (atop[2:0])
      axi_pkg::ATOP_ADD:  return old_v + op_v;
      axi_pkg::ATOP_CLR:  return old_v & ~op_v;
      axi_pkg::ATOP_EOR:  return old_v ^ op_v;
      axi_pkg::ATOP_SET:  return old_v | op_v;
      axi_pkg::ATOP_SMAX: return ($signed(old_v) > $signed(op_v)) ? old_v : op_v;
      axi_pkg::ATOP_SMIN: return ($signed(old_v) < $signed(op_v)) ? old_v : op_v;
      axi_pkg::ATOP_UMAX: return (old_v > op_v) ? old_v : op_v;
      axi_pkg::ATOP_UMIN: return (old_v < op_v) ? old_v : op_v;
      default:            return op_v;
    endcase
  endfunction

  axi_pkg::atop_t cur_atop_c;
  assign cur_atop_c = wr_aw_seen ? wr_atop : noc_req.aw.atop;

  always_comb begin
    noc_resp          = '0;
    noc_resp.ar_ready = rst_ni && !rd_active && !atop_r_pend;
    noc_resp.aw_ready = rst_ni && !wr_aw_seen && !wr_b_pend && !atop_r_pend;
    noc_resp.w_ready  = rst_ni && !wr_b_pend && !atop_r_pend &&
                        (wr_aw_seen || noc_req.aw_valid) &&
                        (!cur_atop_c[axi_pkg::ATOP_R_RESP] || !rd_active);
    noc_resp.b_valid  = wr_b_pend;
    noc_resp.b.id     = wr_b_id;
    noc_resp.b.resp   = wr_b_exokay ? axi_pkg::RESP_EXOKAY : axi_pkg::RESP_OKAY;
    if (atop_r_pend) begin
      noc_resp.r_valid = 1'b1;
      noc_resp.r.id    = atop_r_id;
      noc_resp.r.last  = 1'b1;
      noc_resp.r.resp  = axi_pkg::RESP_OKAY;
      noc_resp.r.data  = atop_r_data;
    end else begin
      noc_resp.r_valid = rd_active;
      noc_resp.r.id    = rd_id;
      noc_resp.r.last  = (rd_rem == 8'd0);
      noc_resp.r.resp  = rd_lock ? axi_pkg::RESP_EXOKAY : axi_pkg::RESP_OKAY;
      noc_resp.r.data  = rd_active ? read_mem(rd_addr) : 64'd0;
    end
  end

  always_ff @(posedge clk_i) begin
    if (!rst_ni) begin
      mtime       <= 64'd0;
      mtimecmp    <= 64'hFFFF_FFFF_FFFF_FFFF;
      uart_lcr    <= 8'd0;
      rd_active   <= 1'b0;
      rd_id       <= '0;
      rd_addr     <= '0;
      rd_size     <= '0;
      rd_rem      <= 8'd0;
      rd_lock     <= 1'b0;
      wr_aw_seen  <= 1'b0;
      wr_b_pend   <= 1'b0;
      wr_id       <= '0;
      wr_b_id     <= '0;
      wr_addr     <= '0;
      wr_size     <= '0;
      wr_atop     <= '0;
      wr_lock     <= 1'b0;
      wr_b_exokay <= 1'b0;
      res_valid   <= 1'b0;
      res_addr    <= '0;
      atop_r_pend <= 1'b0;
      atop_r_id   <= '0;
      atop_r_data <= 64'd0;
    end else begin
      mtime <= mtime + 64'd1;

      if (atop_r_pend) begin
        if (noc_req.r_ready) atop_r_pend <= 1'b0;
      end else if (rd_active) begin
        if (noc_req.r_ready) begin
          if (rd_rem == 8'd0) begin
            rd_active <= 1'b0;
          end else begin
            rd_rem  <= rd_rem - 8'd1;
            rd_addr <= rd_addr + ({{(CVA6Cfg.AxiAddrWidth-8){1'b0}}, 8'd1} << rd_size);
          end
        end
      end else if (noc_req.ar_valid && noc_resp.ar_ready) begin
        rd_active <= 1'b1;
        rd_id     <= noc_req.ar.id;
        rd_addr   <= noc_req.ar.addr;
        rd_size   <= noc_req.ar.size;
        rd_rem    <= noc_req.ar.len;
        rd_lock   <= noc_req.ar.lock;
        if (noc_req.ar.lock) begin
          res_valid <= 1'b1;
          res_addr  <= noc_req.ar.addr;
        end
      end

      if (wr_b_pend) begin
        if (noc_req.b_ready) wr_b_pend <= 1'b0;
      end else begin
        logic [CVA6Cfg.AxiAddrWidth-1:0] cur_addr;
        logic [CVA6Cfg.AxiIdWidth-1:0]   cur_id;
        axi_pkg::size_t                  cur_size;
        axi_pkg::atop_t                  cur_atop;
        logic                            cur_lock;
        cur_addr = wr_aw_seen ? wr_addr : noc_req.aw.addr;
        cur_id   = wr_aw_seen ? wr_id   : noc_req.aw.id;
        cur_size = wr_aw_seen ? wr_size : noc_req.aw.size;
        cur_atop = wr_aw_seen ? wr_atop : noc_req.aw.atop;
        cur_lock = wr_aw_seen ? wr_lock : noc_req.aw.lock;

        if (noc_req.aw_valid && noc_resp.aw_ready && !(noc_req.w_valid && noc_resp.w_ready)) begin
          wr_aw_seen <= 1'b1;
          wr_addr    <= noc_req.aw.addr;
          wr_id      <= noc_req.aw.id;
          wr_size    <= noc_req.aw.size;
          wr_atop    <= noc_req.aw.atop;
          wr_lock    <= noc_req.aw.lock;
        end

        if (noc_req.w_valid && noc_resp.w_ready) begin
          logic ex_ok;
          ex_ok = cur_lock && res_valid && (res_addr[63:3] == cur_addr[63:3]);
          if (res_valid && (res_addr[63:3] == cur_addr[63:3])) res_valid <= 1'b0;
          wr_b_exokay <= ex_ok;
          if (cur_lock && !ex_ok) begin
            // Failed SC: do not write
          end else if (cur_addr >= 64'h0000_0000_8000_0000 && cur_addr < 64'h0000_0000_8200_0000) begin
            logic [63:0] off64;
            off64 = {39'd0, cur_addr[24:3], 3'd0};
            if (cur_atop != 6'd0) begin
              logic [63:0] cur, nxt;
              cur = dpi_ram_read64(off64);
              nxt = cur;
              if (cur_size == 3'd2) begin
                if (cur_addr[2])
                  nxt[63:32] = do_amo32(cur[63:32], noc_req.w.data[63:32], cur_atop);
                else
                  nxt[31:0]  = do_amo32(cur[31:0],  noc_req.w.data[31:0],  cur_atop);
              end else begin
                nxt = do_amo64(cur, noc_req.w.data, cur_atop);
              end
              dpi_ram_write64(off64, nxt, 8'hFF);
              if (cur_atop[axi_pkg::ATOP_R_RESP]) begin
                atop_r_pend <= 1'b1;
                atop_r_id   <= cur_id;
                atop_r_data <= cur;
              end
            end else begin
              dpi_ram_write64(off64, noc_req.w.data, noc_req.w.strb);
            end
          end else if (cur_addr[63:3] == (64'h0000_0000_0200_4000 >> 3)) begin
            for (int b = 0; b < 8; b++) begin
              if (noc_req.w.strb[b]) mtimecmp[b*8 +: 8] <= noc_req.w.data[b*8 +: 8];
            end
          end else if (cur_addr >= 64'h0000_0000_1000_0000 && cur_addr < 64'h0000_0000_1000_0100) begin
            if (noc_req.w.strb[3]) uart_lcr <= noc_req.w.data[31:24];
            if (noc_req.w.strb[0] && !uart_lcr[7]) begin
              dpi_uart_tx(noc_req.w.data[7:0]);
            end
          end else if (cur_addr == 64'h0000_0000_0010_0000) begin
            if ((noc_req.w.data[15:0] == 16'h5555) || (noc_req.w.data[15:0] == 16'h7777)) begin
              dpi_sim_exit(0);
            end
          end else if (cur_addr == 64'h0000_0000_1000_1000) begin
            dpi_sim_exit(0);
          end
          wr_aw_seen <= 1'b0;
          wr_b_pend  <= 1'b1;
          wr_b_id    <= cur_id;
        end
      end
    end
  end
endmodule
