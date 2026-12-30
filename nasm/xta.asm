; What cpu.h needs that C can't do: far functions, C calling convention.
; Everything here runs on a 386 or later only.
          cpu 686
          bits 16

SEGMENT XTA_TEXT public class=CODE align=16
          global _a_ne,_a_fpuin,_a_cpuid,_a_rdmsr,_a_cr0,_a_v86,_a_et,_a_nexgen,_a_div52
          global _a_tr4,_a_adds,_a_fdiv,_a_cyr,_a_cyw

; void a_cpuid(u32 leaf, u32 sub, u32 __far *r): eax ebx ecx edx
_a_cpuid:
          push    bp
          mov     bp,sp
          pushad
          push    es
          mov     eax,[bp+6]
          mov     ecx,[bp+10]
          cpuid
          les     di,[bp+14]
          mov     [es:di],eax
          mov     [es:di+4],ebx
          mov     [es:di+8],ecx
          mov     [es:di+12],edx
          pop     es
          popad
          pop     bp
          retf

; Runs with INT 6 and INT 13 (invalid instruction, general protection) here,
; so that an instruction the CPU doesn't have can be tried. The handler skips
; as many bytes as skip says. Interrupts stay off: IRQ 5 uses INT 13 too.
; Real mode only.
skip      dw 0
failed    db 0
old6      dd 0
old13     dd 0
trap:
          push    bp
          mov     bp,sp
          push    ax
          mov     ax,[cs:skip]
          add     [bp+2],ax
          mov     byte [cs:failed],1
          pop     ax
          pop     bp
          iret
hook:
          push    es
          push    eax
          push    word 0
          pop     es
          mov     eax,[es:6*4]
          mov     [cs:old6],eax
          mov     eax,[es:13*4]
          mov     [cs:old13],eax
          mov     ax,cs
          shl     eax,16
          mov     ax,trap
          mov     [es:6*4],eax
          mov     [es:13*4],eax
          mov     byte [cs:failed],0
          pop     eax
          pop     es
          ret
unhook:
          push    es
          push    eax
          push    word 0
          pop     es
          mov     eax,[cs:old6]
          mov     [es:6*4],eax
          mov     eax,[cs:old13]
          mov     [es:13*4],eax
          pop     eax
          pop     es
          ret

; int a_rdmsr(u32 number, u32 __far *r): 1 if the register is there; eax edx
_a_rdmsr:
          push    bp
          mov     bp,sp
          pushad
          push    es
          pushf
          cli
          call    hook
          mov     word [cs:skip],2
          mov     ecx,[bp+6]
          xor     eax,eax
          xor     edx,edx
          rdmsr
          call    unhook
          popf
          les     di,[bp+10]
          mov     [es:di],eax
          mov     [es:di+4],edx
          pop     es
          popad
          mov     al,[cs:failed]
          xor     al,1
          cbw
          pop     bp
          retf

; u32 a_cr0(void)
_a_cr0:
          mov     eax,cr0
          mov     edx,eax
          shr     edx,16
          retf

; int a_v86(void): 1 in V86 mode
_a_v86:
          smsw    ax
          and     ax,1
          retf

; int a_fpuin(void): 1 if the FPU is in the CPU: FLD1 and FSTP together take less
; than half of a DIV by a doubleword (38 clocks). A coprocessor gets both over
; the bus, and needs longer than a whole one. Best of 4, for refresh and the like
%macro FPUT 2                           ; count loops of the code in %1, to %2
          mov     al,0
          out     43h,al
          in      al,40h
          mov     bl,al
          in      al,40h
          mov     bh,al
          mov     cx,50
%%n:
          %1
          loop    %%n
          mov     al,0
          out     43h,al
          in      al,40h
          mov     ah,al
          in      al,40h
          xchg    al,ah
          sub     bx,ax
          cmp     bx,%2
          jae     short %%s
          mov     %2,bx
%%s:
%endmacro
%macro FPUP 0
          %rep 8
          fld1
          fstp    st0
          %endrep
%endmacro
%macro FDIVP 0
          %rep 8
          xor     edx,edx
          mov     eax,12345678h
          div     ebp
          %endrep
%endmacro
_a_fpuin:
          push    ebp
          push    ebx
          push    si
          push    di
          pushf
          cli
          fninit
          mov     ebp,7
          mov     si,0FFFFh
          mov     di,si
          %rep 4
          FPUT    FPUP,si
          FPUT    FDIVP,di
          %endrep
          fninit
          popf
          xor     ax,ax
          shl     si,1
          jc      short .no
          cmp     si,di
          jae     short .no
          inc     ax
.no:
          pop     di
          pop     si
          pop     ebx
          pop     ebp
          retf

; int a_ne(void): 1 if CR0.NE can be changed: the FPU is in the CPU
_a_ne:
          push    ebx
          pushf
          cli
          mov     ebx,cr0
          mov     eax,ebx
          xor     al,20h
          mov     cr0,eax
          jmp     short $+2
          mov     eax,cr0
          mov     cr0,ebx
          popf
          xor     eax,ebx
          pop     ebx
          shr     ax,5
          and     ax,1
          retf

; int a_et(void): 1 if CR0.ET can be cleared, as on a 386DX and a Cx486DLC.
; It is always set on a 386SX and a Cx486SLC. Real mode only.
_a_et:
          push    ebx
          pushf
          cli
          mov     ebx,cr0
          mov     eax,ebx
          and     al,0EFh
          mov     cr0,eax
          jmp     short $+2
          mov     eax,cr0
          mov     cr0,ebx
          popf
          pop     ebx
          shr     ax,4
          not     ax
          and     ax,1
          retf

; int a_nexgen(void): 1 if a division leaves the zero flag as it was. For a
; CPU known to be 386 class: the Cyrix chips do so, too
_a_nexgen:
          push    cx
          push    dx
          mov     ax,5555h
          xor     dx,dx                 ; sets the zero flag
          mov     cx,2
          div     cx
          mov     ax,1
          jz      short .yes
          dec     ax
.yes:
          pop     dx
          pop     cx
          retf

; int a_div52(void): Cyrix's 5/2 test, 1 if no flag changes
_a_div52:
          push    bx
          xor     ax,ax
          sahf
          mov     ax,5
          mov     bx,2
          div     bl
          lahf
          cmp     ah,2
          mov     ax,1
          je      short .yes
          dec     ax
.yes:
          pop     bx
          retf

; int a_tr4(void): TI's test for a TI486SXL(C). Bit 9 of the cache tag stays
; set with 1 KB of cache, not with 8 KB. 0: 1 KB, 1: 8 KB, -1: no such register,
; 2: not even bit 16 stayed set, as in an emulator without these registers
_a_tr4:
          push    ebx
          pushf
          cli
          call    hook
          mov     word [cs:skip],3
          mov     eax,10200h
          db      0Fh,26h,0E0h          ; mov tr4,eax
          mov     eax,1
          db      0Fh,26h,0E8h          ; mov tr5,eax: write
          inc     ax
          db      0Fh,26h,0E8h          ; mov tr5,eax: read
          xor     eax,eax
          db      0Fh,24h,0E3h          ; mov ebx,tr4
          mov     al,[cs:failed]
          mov     word [cs:skip],2
          wbinvd
          mov     [cs:failed],al
          call    unhook
          popf
          mov     ax,-1
          cmp     byte [cs:failed],0
          jne     short .done
          inc     ax
          test    bh,2
          jnz     short .done
          inc     ax
          test    ebx,10000h
          jnz     short .done
          inc     ax
.done:
          pop     ebx
          retf

; void a_adds(u16 rounds, int half): rounds x 256 ADDs, or 128. Each needs the
; one before and takes 1 clock on 486 class CPUs. No memory is touched.
_a_adds:
          push    bp
          mov     bp,sp
          push    ax
          push    bx
          push    cx
          mov     cx,[bp+6]
          cmp     word [bp+8],0
          jne     near .half
          align   16
.all:
          times 256 add ax,bx
          dec     cx
          jnz     near .all
          jmp     near .out
          align   16
.half:
          times 128 add ax,bx
          dec     cx
          jnz     near .half
.out:
          pop     cx
          pop     bx
          pop     ax
          pop     bp
          retf

; int a_fdiv(void): 1 if the FPU divides 4195835 by 3145727 wrongly
          align   4
fd_x      dd 4195835
fd_y      dd 3145727
fd_r      dd 0
_a_fdiv:
          fninit
          fild    dword [cs:fd_x]
          fild    dword [cs:fd_x]
          fidiv   dword [cs:fd_y]
          fimul   dword [cs:fd_y]
          fsubp   st1,st0               ; 0, or 256 with the bug
          fistp   dword [cs:fd_r]
          fwait
          fninit
          xor     ax,ax
          cmp     dword [cs:fd_r],0
          je      short .good
          inc     ax
.good:
          retf

; int a_cyr(int index), void a_cyw(int index, int value): Cyrix configuration
; registers. Every access to port 23h needs the index again.
_a_cyr:
          push    bp
          mov     bp,sp
          pushf
          cli
          mov     al,[bp+6]
          out     22h,al
          jmp     short $+2
          in      al,23h
          popf
          xor     ah,ah
          pop     bp
          retf
_a_cyw:
          push    bp
          mov     bp,sp
          push    ax
          pushf
          cli
          mov     al,[bp+6]
          out     22h,al
          jmp     short $+2
          mov     al,[bp+8]
          out     23h,al
          popf
          pop     ax
          pop     bp
          retf

; void a_walk(u16 rounds, u32 pos, u32 mask, u32 step, u32 flip, int mode)
; 4 accesses a round, to 110000h + pos; then pos = (pos + step) & mask, and
; every second one flip bytes higher. mode 0 reads, 1 also writes the value
; back, 2 no memory access. Real mode with 4 GB segment limits (InitXMSAccess).
; The next address waits for the value read, on CPUs that work out of order too.
%macro WALK 1
          align   16
%%next:
  %rep 4
    %if %1 = 2
          mov     eax,ecx
    %else
          mov     eax,[esi+ebx]
    %endif
    %if %1 = 1
          mov     [esi+ebx],eax
    %endif
          and     eax,0
          add     ebx,eax
          add     ebx,edx
          and     ebx,ebp
          xor     esi,edi
  %endrep
          dec     cx
          jnz     near %%next
          jmp     near walked
%endmacro
; void a_base(u32 address): where a_walk's pos 0 is, instead of 110000h
          global _a_base
WalkBase  dd 110000h
_a_base:
          push    bp
          mov     bp,sp
          push    eax
          mov     eax,[bp+6]
          mov     [cs:WalkBase],eax
          pop     eax
          pop     bp
          retf
          global _a_walk
_a_walk:
          push    bp
          mov     bp,sp
          pushad
          push    ds
          xor     ecx,ecx
          mov     cx,[bp+6]
          mov     ebx,[bp+8]
          mov     edx,[bp+16]
          mov     edi,[bp+20]
          mov     al,[bp+24]
          mov     esi,[cs:WalkBase]
          mov     ebp,[bp+12]
          push    word 0
          pop     ds
          cmp     al,1
          je      near walk1
          ja      near walk2
          WALK 0
walk1:    WALK 1
walk2:    WALK 2
walked:
          pop     ds
          popad
          pop     bp
          retf

; void a_rom(u16 seg, u16 n, int mode): n reads 64 bytes apart in one segment,
; each waiting for the one before; mode 0 dwords, 1 bytes, 2 none
          global _a_rom
_a_rom:
          push    bp
          mov     bp,sp
          pushad
          push    es
          mov     es,[bp+6]
          mov     cx,[bp+8]
          xor     si,si
          xor     eax,eax
          cmp     word [bp+10],1
          je      short .bytes
          ja      short .none
          align   16
.dwords:  mov     eax,[es:si]
          and     eax,0
          add     si,ax
          add     si,64
          dec     cx
          jnz     short .dwords
          jmp     short .done
          align   16
.bytes:   mov     al,[es:si]
          and     eax,0
          add     si,ax
          add     si,64
          dec     cx
          jnz     short .bytes
          jmp     short .done
          align   16
.none:    and     eax,0
          add     si,ax
          add     si,64
          dec     cx
          jnz     short .none
.done:    pop     es
          popad
          pop     bp
          retf

; void a_int(int no, struct rg __far *r): ax bx cx dx si di ds es flags
          global _a_int
_a_int:
          push    bp
          mov     bp,sp
          pushad
          push    ds
          push    es
          mov     al,[bp+6]
          mov     [cs:int_no],al
          jmp     short $+2             ; the instruction below has changed
          les     bx,[bp+8]
          push    es
          push    bx
          mov     ax,[es:bx]
          mov     cx,[es:bx+4]
          mov     dx,[es:bx+6]
          mov     si,[es:bx+8]
          mov     di,[es:bx+10]
          mov     ds,[es:bx+12]
          push    word [es:bx+2]
          mov     es,[es:bx+14]
          pop     bx
          db      0CDh
int_no    db      0
          sti
          cld
          mov     [cs:int_ax],ax
          mov     [cs:int_bx],bx
          mov     [cs:int_es],es
          pushf
          pop     ax
          pop     bx
          pop     es
          mov     [es:bx+16],ax
          mov     ax,[cs:int_ax]
          mov     [es:bx],ax
          mov     ax,[cs:int_bx]
          mov     [es:bx+2],ax
          mov     [es:bx+4],cx
          mov     [es:bx+6],dx
          mov     [es:bx+8],si
          mov     [es:bx+10],di
          mov     [es:bx+12],ds
          mov     ax,[cs:int_es]
          mov     [es:bx+14],ax
          pop     es
          pop     ds
          popad
          pop     bp
          retf
int_ax    dw      0
int_bx    dw      0
int_es    dw      0

; The names pack.h sends as numbers
SEGMENT TOKENS public class=FAR_DATA align=16
          global _tk_tab
_tk_tab:
          incbin  "tokens.bin"
