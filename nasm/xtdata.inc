; DEBUG: registers of the graphics controller, and what PostGraph wants in them
PostRegs  db 0,0, 1,0Fh, 3,0, 5,0, 8,0FFh
PostRegsEnd:
; The block xt.c works on: struct xt in xt.h. Change both together.
          align 2, db 0
XT:
XT_op     dw 0
XT_work   dw 0
XT_drive  db 0
XT_ext    db 0
XT_heads  dd 0
XT_sects  dd 0
XT_tracks dd 0
XT_port   dw 0
XT_slave  db 0
XT_row    db 0
XT_flags  db 0
XT_vendor dw 0
XT_model  dw 0
XT_mhz    dw 0
XT_ratio  dw 0
XT_bench  dw 0
XT_band   dw 0
XT_bios   dw 0
XT_date   dw 0
XT_board  dw 0
XT_chips  dw 0
XT_os     dw 0,0,0
XT_name   dw 0
XT_feat   dd 0
XT_mem    dw 0
XT_l1     dw 0
XT_l2     dw 0
XT_l3     dw 0
XT_hdres  dw 0
XT_memres dw 0
XT_memc   dw 0
XT_pciseg dw 0
XT_pcin   db 0
XT_pcilen db 0
XT_spdseg dw 0
XT_ptser  db 0
XT_pti    dd 0
XT_ptn    dd 0
XT_ptv    dd 0
XT_cclass db 0
XT_cfeat  dd 0
XT_cdivt  dd 0
XT_cmhz   dd 0
XT_cdiv   dd 0
XT_cratio dw 0
XT_cl1    dw 0
XT_cl2    dw 0
XT_cl3    dw 0
XT_cest   db 0
XT_cl1st  db 0
XT_cbugs  db 0
XT_cdir   times 3 db 0
XT_cname  times 34 db 0
XT_ccode  times 24 db 0
XT_nlines dw 0
XT_line   times 14 dw 0
XT_text   times 1200 db 0
XT_chip   times 56 db 0
XT_isa    times 64 db 0
XT_mb     times 32 db 0
XT_ide    times 34 db 0
XT_vga    times 128 db 0
XT_memgr  times 6*70 dd 0
XT_hrow   db 0
XT_drvs   dw XtDrives
XT_mwhat  db 0
XT_mstep  db 0
XT_mloop  dd 0
XT_mbase  dd 0
XT_mtotal dd 0
XT_mleft  dd 0
XT_msum   dd 0
XT_mmore  db 0
XT_mbad   db 0
XT_mbox   times 2*9 db 0
XT_dport  times 16 dw 0
XT_nctl   db 0
XT_order  times 24 db 0
XT_ctl    times 6*34 db 0
XT_aport  times 4 dw 0
XT_asize  times 8 dd 0
XT_vkb    dd 0
XT_vkbs   dd 0
XT_oem    dw VESAOEMString
XT_boxes  dw BoxPtr
XT_match  db 0
XT_pnp    dw PnPDevs,AdrNameISAPnP,CurrCSN
XT_sata   dw 0
XT_hba    times 6*20 db 0
XT_noprobe db 0
XT_vname  times 32 db 0
XT_empty  db 0
XT_debug  db 0
XT_end:
