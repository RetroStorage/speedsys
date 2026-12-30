; The VL-bus IDE probes of Douglar's vlbide.asm (CC0, from VLBPIO; keep the copy
; as it is), for vlb.h. Left out: Holtek and SiS, whose probes change the disk's
; timing, and QDI, ADI/2 and Winbond, which vlb.h does itself. No timing is set.
; Runs on a 386 or later only.
          cpu 386
          bits 16
%define VLB_NO_HOLTEK
%define VLB_NO_SIS
%define VLB_NO_QDI
%define VLB_NO_ADI2
%define VLB_NO_WINBOND

SEGMENT .vlb1 public class=CODE align=16
          global _a_vlprobe
; int __far __cdecl a_vlprobe(int id): the chip's info byte, -1 when it isn't there
_a_vlprobe:
          push    bp
          mov     bp,sp
          mov     ax,[bp+6]
          push    bx
          push    cx
          push    dx
          push    si
          push    di
          push    ds
          push    es
          cld
          call    VLB_Probe
          mov     al,ah
          mov     ah,0
          jnc     .r
          mov     ax,-1
.r:       pop     es
          pop     ds
          pop     di
          pop     si
          pop     dx
          pop     cx
          pop     bx
          pop     bp
          retf

%include "vlbide.asm"
