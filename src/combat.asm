// The VIC reports sprite slots. Keep their identities and positions from the
// frame that produced the collision, even after the next frame assigns slots.
combat:
{
    .label MISSILE = $7f
    .const EMPTY = $ff

    latch:
        lda shadowd01f
        sta bg_hits
        ldx #2
    !beam:
        lda bg_hits
        and target_bits + 2,x
        beq !miss+
        lda shown_targets + 2,x
        bpl !save+
    !miss:
        lda #EMPTY
    !save:
        sta beam_targets,x
        dex
        bpl !beam-

        lda #EMPTY
        sta ram_target
        lda shadowd01e
        and #3
        beq !done+
        // The VIC flags every participating sprite. Check proximity to
        // identify which contacts involve the helicopter.
        ldx #4
    !ram:
        lda shadowd01e
        and target_bits,x
        beq !next+
        ldy shown_targets,x
        bmi !next+
        cpy #MISSILE
        beq !distance+
        lda enemies.status,y
        and #enemies.STATUS_ALIVE
        beq !next+
    !distance:
        lda shown_y + 3,x
        sec
        sbc shown_y
        clc
        adc #20
        cmp #41
        bcs !next+
        lda shown_x + 3,x
        sec
        sbc shown_x
        sta delta_x
        lda shown_xh + 3,x
        sbc shown_xh
        beq !right+
        cmp #$ff
        bne !next+
        lda delta_x
        cmp #256 - 23
        bcs !contact+
        bcc !next+
    !right:
        lda delta_x
        cmp #48
        bcs !next+
    !contact:
        sty ram_target
        rts
    !next:
        dex
        bpl !ram-
    !done:
        rts

    show:
        ldx #4
    !copy:
        lda sprxl + 3,x
        sta shown_x + 3,x
        lda sprxh + 3,x
        sta shown_xh + 3,x
        lda spry + 3,x
        sta shown_y + 3,x
        // All live enemy and missile graphics precede the explosion graphics.
        ldy #EMPTY
        lda sprf + 3,x
        cmp #[explosion_sprite & $3fff] / 64
        bcs !save+
        ldy #MISSILE
        cpx #2
        bcc !save+
        ldy enemies.reverselut - 2,x
    !save:
        tya
        sta shown_targets,x
        dex
        bpl !copy-
        lda sprxl
        sta shown_x
        lda sprxh
        sta shown_xh
        lda spry
        sta shown_y
        rts

    beam_hits:
        ldx #2
    !check:
        ldy beam_targets,x
        bmi !next+
        txa
        pha
        jsr destroy_enemy
        pla
        tax
    !next:
        dex
        bpl !check-
        rts

    destroy_enemy:
        lda enemies.status,y
        and #enemies.STATUS_ALIVE
        beq !done+
        tya
        pha
        // add_score clobbers X and Y.
        lda enemies.status,y
        bmi !jet+
        lda #1
        bne !add+
    !jet:
        lda #2
    !add:
        jsr add_score
        dec nenemies
        pla
        tay
        lda enemies.status,y
        and #$ff - enemies.STATUS_ALIVE
        ora #enemies.STATUS_EXPLODING
        sta enemies.status,y
        lda #7
        sta enemies.enemy_clock,y

        lda radar.enemy_previous_addr,y
        sta p0radar
        ldx radar.enemy_previous_off,y
        lda radar.enemy_previous_y,y
        tay
        lda (p0radar),y
        and andmask,x
        sta (p0radar),y
        iny
        lda (p0radar),y
        and andmask,x
        sta (p0radar),y
        :sfx(sfx_bexplosion,2)
    !done:
        rts

    bg_hits:       .byte 0
    ram_target:    .byte EMPTY
    beam_targets:  .fill 3, EMPTY
    shown_targets: .fill 5, EMPTY
    shown_x:       .fill 8, 0
    shown_xh:      .fill 8, 0
    shown_y:       .fill 8, 0
    delta_x:       .byte 0
    target_bits:   .byte $08, $10, $20, $40, $80
}
