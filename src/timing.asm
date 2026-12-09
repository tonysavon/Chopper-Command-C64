video:
{
    .const PAL_HZ = 985248 / (312 * 63)
    .const NTSC_HZ = 1022727 / (263 * 65)
    .const OLD_NTSC_HZ = 1022727 / (262 * 64)
    .const NTSC_SKIP = round(65536 * (1 - PAL_HZ / NTSC_HZ))
    .const OLD_NTSC_SKIP = round(65536 * (1 - PAL_HZ / OLD_NTSC_HZ))

    // Measure the high half of the raster count with IRQs disabled.
    detect:
        ldx #0
    !low:
        bit $d011
        bmi !low-
    !high:
        bit $d011
        bpl !high-
    !measure:
        lda $d012
        cmp #32
        bcs !pal+               // PAL reaches line 288.
        cmp #6
        bcc !check_wrap+
        ldx #1                  // The newer NTSC VIC reaches line 262.
    !check_wrap:
        bit $d011
        bmi !measure-
        cpx #1
        beq !ntsc+
        ldx #<OLD_NTSC_SKIP
        ldy #>OLD_NTSC_SKIP
        bne !store+
    !ntsc:
        ldx #<NTSC_SKIP
        ldy #>NTSC_SKIP
    !store:
        stx skip_step
        sty skip_step + 1
        lda #23                 // Give the beam update more time after line 247.
        sta top_line
    !pal:
        rts

    // Carry is set when NTSC needs to repeat the previous gameplay frame.
    skip_frame:
        lda skip_step + 1
        beq !pal+
        clc
        lda skip_acc
        adc skip_step
        sta skip_acc
        lda skip_acc + 1
        adc skip_step + 1
        sta skip_acc + 1
        rts
    !pal:
        clc
        rts

    // Retain the original vblank position for updates during explosions.
    game_vsync:
        pha
    !wait:
        jsr vsync
        lda game_tick
        beq !wait-
        pla
        rts

    skip_step: .word 0
    skip_acc:  .word 0
    top_line:  .byte 8
    game_tick: .byte 0
}

title_music:
{
    // The title loop arms a one-shot at PAL speed on either VIC.
    start:
        lda #16
        sta $dd04
        lda #0
        sta $dd05
        lda #$81
        sta $dd0d
        rts

    stop:
        lda #0
        sta $dd0e
        lda #$7f
        sta $dd0d
        lda $dd0d
        lda #<nmi
        sta $fffa
        lda #>nmi
        sta $fffb
        rts

    nmi:
        pha
        lda $dd0d
        and #1
        beq !done+
        txa
        pha
        tya
        pha
        jsr sid.play
        pla
        tay
        pla
        tax
    !done:
        pla
        rti
}
