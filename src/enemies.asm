// Each convoy group carries three aircraft slots with separate altitude bands.
// Their positions drift with the convoy. Aircraft in view can turn, change
// altitude, and launch a missile when the shared missile pair is available.

enemies:
{
	.label STATUS_PLANE = 		%10000000	//plane or chopper. 0 = chopper, 1 = plane
	.label STATUS_ALIVE 	 = 	%01000000	//alive
	.label STATUS_EXPLODING	 =  %00100000   //if the enemy is exploding it won't interact with the rest of the world.
	.label STATUS_XDIRECTION = 	%00000001	//going left or right. 0 = goes right, 1 goes left

	.const PATROL_LEFT            = 4
	.const PATROL_RIGHT           = 251
	.const EARLY_TURN_X           = 68    // ~26% across patrol span, matching Atari Zone 2 ($28/$9C)
	.const MIN_YDELTA             = 4
	.const MAX_YDELTA             = 20    // 17px band height, matching Atari's 15-16 scanline bands
	.const YDIR_HOLD_FRAMES       = 5     // 5 frames @ 50Hz = 0.10s, matching Atari's 6 frames @ 60Hz
	.const OFFSCREEN_ATTACK_TICKS = 213   // 213 frames @ 50Hz = 4.26s, matching Atari's 256 frames @ 60Hz
	 
	//call at level start to place the enemies
	deploy:
			lda #12
			sta nenemies

	redeploy:
			lda nenemies
			sta p0tmp

			ldx #0
		!:
			lda #0
			sta xdelta_sub,x
			sta enemy_clock,x
			
			lda enemypos_init_l,x
			sta xpos_l,x
			lda enemypos_init_h,x
			sta xpos_h,x
			
			jsr random_
			anc #63
			adc #32
			sta xdelta,x
			lda random_.random + 1
			anc #127
			adc xdelta,x
							//it'll be a random numeber between 32 and 224
			sta xdelta,x
			
			lda random_.random + 0
			anc #15
			adc #4			//range 4-19 within MIN_YDELTA..MAX_YDELTA
			sta ydelta,x	
			
			lda p0tmp
			beq !dead_slot+
			dec p0tmp
			lda random_.random + 2
			and #[STATUS_PLANE | STATUS_XDIRECTION]
			ora #STATUS_ALIVE
			bne !store_status+
		!dead_slot:
			lda #0
		!store_status:
			sta status,x
			
			inx
			cpx #12
			bne !-			
			
			lda #0
			sta phase_timer
			sta early_turn
			sta vertical_pattern
			lda #1
			sta ydir_timer
			lda #OFFSCREEN_ATTACK_TICKS
			sta offscreen_attack_timer

			lda #$20  //jsr
			sta updateonly
						
			rts

		//First part of the AI of the enemies.
		update:
			// Move all 12 patrol anchors left in lockstep with the convoy.
			ldx #11
		!:
			sec
			lda xpos_l,x
			sbc vans.convoy_step
			sta xpos_l,x
			lda xpos_h,x
			sbc #0
			bpl !no_wrap+
			clc
			adc #$0a
		!no_wrap:
			sta xpos_h,x
			dex
			bpl !-
			jmp !ai_tick+

		!ai_tick:
			dec phase_timer
			bpl !phase_ok+
			lda #0
			ldx level
			cpx #3
			bcs !store_phase+
			lda #3
			sec
			sbc level
		!store_phase:
			sta phase_timer
			jsr random_
			lda random_.random
			eor speed + 1
			eor camera_x + 1
			and #1
			sta early_turn
		!phase_ok:

			dec ydir_timer
			bne !ydir_ok+
			lda #YDIR_HOLD_FRAMES
			sta ydir_timer
			jsr random_
			lda random_.random
			sta vertical_pattern
		!ydir_ok:

			jsr random_
			lda random_.random
			sta frame_fire_pick
			jmp !displ+

			
			
			
		//draws the enemies. It can also apply the second part of the AI				
		draw:	
		!displ:	

			lda #[empty_sprite & $3fff] / 64
			
			sta sprf + 5
			sta sprf + 6
			sta sprf + 7
			
			lda #$ff
			sta reverselut
			sta reverselut + 1
			sta reverselut + 2
			
			
			//we need to account for the border.
			lda camera_x + 1
			sec
			sbc #24
			sta p0tmp + 2
			lda camera_x + 2
			sbc #0
			sta p0tmp + 3
	
			ldy #11 //loop on enemies
			ldx #2  //loop on hw spr
		!displayloop:
			lda status,y
			and #STATUS_ALIVE | STATUS_EXPLODING
			bne !alive+
			jmp !next+
		!alive:
			lda xpos_l,y
			clc
			adc xdelta,y
			sta p0tmp
			lda xpos_h,y
			adc #0
			sta p0tmp + 1
			
			sec
			lda	p0tmp
			sbc p0tmp + 2 //camera_x + 1
			sta p0tmp 
			lda p0tmp + 1
			sbc p0tmp + 3 //camera_x + 2
			
			bpl !skp+
			
			clc
			adc #$0a
			jmp !noov+
			
			//sta p0tmp + 1
		!skp:	
			cmp #$0a
			bcc !noov+
			
			//lda p0tmp + 1
			sbc #$0a
			
		!noov:	
			sta p0tmp + 1
			
			cmp #>348 //#>336 
			bcc !ondisplay+			
			beq !skp+
			jmp !next+
	!skp:	lda p0tmp
			cmp #<348 //<336
			bcc !ondisplay+
			jmp !next+
		
		!ondisplay:
			tya 
			sta reverselut,x
			
			//first, check if it's exploding
			lda status,y
			and #STATUS_EXPLODING
			beq !skp+
			//inc $d020
			lda enemies.enemy_clock,y
			alr #6
			eor #3
			adc #[explosion_sprite & $3fff] / 64
			sta sprf + 5,x
			lda #1
			sta sprc + 5,x
			lda enemies.enemy_clock,y
			sec
			sbc #1
			sta enemies.enemy_clock,y
			bne !nodone+
			lda #0
			sta status,y
			
		!nodone:	
			jmp !pos+
			
		!skp:	
			lda status,y
			//and #STATUS_PLANE
			bmi !plane+
		//heli
			lda #1
			sta sprc + 5,x
	
			lda enemy_clock,y
			beq !rot+
			sec
			sbc #2
			sta enemy_clock,y
			lda #[enemy2_sprite & $3fff] / 64 + 2
			sta sprf + 5,x
			jmp !pos+
				
		!rot:	
			lda clock
			alr #%00000010
			adc #[enemy2_sprite & $3fff] / 64
			sta sprf + 5,x
			lda status,y
			anc #STATUS_XDIRECTION
			beq !pos+
			lda sprf + 5,x
			adc #3
			sta sprf + 5,x
			jmp !pos+
					
		!plane:
			lda #6
			sta sprc + 5,x
			lda enemy_clock,y
			beq !skp+
			sec
			sbc #1
			sta enemy_clock,y
			lsr
			lsr
		!skp:
			clc			
			adc #[enemy1_sprite & $3fff] / 64
			sta sprf + 5,x
			lda status,y
			anc #STATUS_XDIRECTION
			beq !pos+
			lda sprf + 5,x
			adc #4
			sta sprf + 5,x	
		!pos:
			
			lda p0tmp
			sta sprxl + 5,x
			lda p0tmp + 1
			sta sprxh + 5,x 
			
			lda enemies.ypos,y
			clc
			adc enemies.ydelta,y
			sta spry + 5,x

			//now we must also apply the second part of the AI, unless the craft is exploding
		
			lda enemies.status,y
			and #STATUS_EXPLODING
			bne !skp+
			
	updateonly:		
			jsr move_enemy	//this can be forced off by writing $2c (bit opcode) to updateonly  			
	!skp:	
			
		!next:
			dex
			bpl !+
		
			ldx #2
		!:	
			dey
			bmi !done+
			jmp !displayloop-	
		!done:
			lda updateonly
			cmp #$20
			bne !ret+
			jsr offscreen_attack
		!ret:
			rts


	offscreen_attack:
			dec offscreen_attack_timer
			bne !abort+
			lda #OFFSCREEN_ATTACK_TICKS
			sta offscreen_attack_timer

			jsr random_
			lda random_.random
			and #$03
			sta p0tmp
			asl
			clc
			adc p0tmp
			sta p0tmp		// base = group * 3 (0, 3, 6, 9)

			// Skip if this group is currently on screen.
			ldx #2
		!chk_screen:
			lda vans.reverselut,x
			bmi !chk_enemy+
			sec
			sbc p0tmp
			cmp #3
			bcc !abort+
		!chk_enemy:
			lda reverselut,x
			bmi !next_slot+
			sec
			sbc p0tmp
			cmp #3
			bcc !abort+
		!next_slot:
			dex
			bpl !chk_screen-

			// Require at least one alive enemy in the group.
			ldx p0tmp
			lda status,x
			ora status + 1,x
			ora status + 2,x
			and #STATUS_ALIVE
			beq !abort+

			// 75% chance to destroy one of the 3 trucks (1..3 -> 0..2).
			lda random_.random + 1
			and #$03
			beq !abort+
			sec
			sbc #1
			clc
			adc p0tmp
			tax
			lda #0
			sta vans.status,x
		!abort:
			rts


	move_enemy:
			// Launch a missile if the shared pair is free and this slot matches this frame's pick.
			lda bullet.alive
			ora bullet.alive + 1
			bne !horiz+

			txa
			eor frame_fire_pick
			and #$03
			bne !horiz+

			jsr bullet.fire

		!horiz:
			lda status,y
			bmi !use_jet+
			lda enemy_heli_xspeed
			sta p0tmp + 4
			lda enemy_heli_xspeed + 1
			sta p0tmp + 5
			jmp !got_speed+
		!use_jet:
			lda enemy_jet_xspeed
			sta p0tmp + 4
			lda enemy_jet_xspeed + 1
			sta p0tmp + 5
		!got_speed:

			lda status,y
			and #STATUS_XDIRECTION
			bne !left+

		// Going right (relative to convoy)
			lda xdelta,y
			sta p0tmp + 6
			lda xdelta_sub,y
			clc
			adc p0tmp + 4
			sta xdelta_sub,y
			lda xdelta,y
			adc p0tmp + 5
			bcs !clamp_right+
			cmp #PATROL_RIGHT
			bcs !clamp_right+
			sta xdelta,y

			lda early_turn
			beq !vertical+
			lda p0tmp + 6
			cmp #EARLY_TURN_X
			bcs !vertical+
			lda xdelta,y
			cmp #EARLY_TURN_X
			bcc !vertical+
			bcs !flip_x+

		!clamp_right:
			lda #PATROL_RIGHT
			sta xdelta,y
			jmp !flip_x+

		!left:
			lda xdelta_sub,y
			sec
			sbc p0tmp + 4
			sta xdelta_sub,y
			lda xdelta,y
			sbc p0tmp + 5
			bcc !clamp_left+
			cmp #PATROL_LEFT
			bcc !clamp_left+
			sta xdelta,y
			jmp !vertical+

		!clamp_left:
			lda #PATROL_LEFT
			sta xdelta,y

		!flip_x:
			lda status,y
			eor #STATUS_XDIRECTION
			sta status,y
			lda #16
			sta enemy_clock,y

		!vertical:
			lda vertical_pattern
			cpx #0
			beq !vbits+
			lsr
			lsr
			cpx #1
			beq !vbits+
			lsr
			lsr
		!vbits:
			and #$03
			beq !move_up+
			cmp #$03
			beq !move_down+
			rts

		!move_up:
			lda ydelta,y
			cmp #MIN_YDELTA
			bcc !vdone+
			beq !vdone+
			sec
			sbc #1
			sta ydelta,y
		!vdone:
			rts

		!move_down:
			lda ydelta,y
			cmp #MAX_YDELTA
			bcs !vdone-
			clc
			adc #1
			sta ydelta,y
			rts
						
			
	.const init_list = List()
		.for (var group = 0; group < 4; group ++)
			.for (var i = 0; i < 3; i++)
				.eval init_list.add($0000 + $180 + $280 * group - 36)

	enemypos_init_l:
	.fill 12,<init_list.get(i)
	enemypos_init_h:
	.fill 12,>init_list.get(i)
		
	
	//left end of the enemy motion range
	xpos_l:
	.fill 12,0
	
	xpos_h:
	.fill 12,0
		
	ypos:
	.for (var i = 0; i < 4; i++)
	{
		.byte MINY, MINY + 32, MINY + 64
	}
	
	
	xdelta:	//current position within the motion range
	.fill 12,0
	
	xdelta_sub: //subpixel accuracy for xdelta
	.fill 12,0
	
	ydelta:
	.fill 12,0
	
	enemy_clock:
	.fill 12,0 //used for enemy animations
	
	status:
	.fill 12,0
	
	
	reverselut:	//this associates the hw sprite number (0-2) to the enemy logical number (0-11)
	.fill 3, $ff //ff means it's not associated

	phase_timer:            .byte 0
	early_turn:             .byte 0
	ydir_timer:             .byte 0
	vertical_pattern:       .byte 0
	frame_fire_pick:        .byte 0
	offscreen_attack_timer: .byte 0

}	



//there are 12 trucks. 4 convoys of 3 trucks. They move as a single object, but we still store all 12 of them for sake of consistency
//there are never more than three vans on screen at the same time, which would be awesome if we were using sprites. But we can't.

vans:
{
	.const CONVOY_SPEED_LO = $66   // 2.40 C64 px/frame @ 50Hz = 0.375 sw/s (matches Atari 1 px/f @ 60Hz)
	.const CONVOY_SPEED_HI = 2

	deploy:
			ldx #11
			lda #1
		!:
			sta status,x
			dex
			bpl !-

	reset_pos:
			ldx #11
		!:
			lda vanpos_init_l,x
			sta xpos_l,x
			lda vanpos_init_h,x
			sta xpos_h,x
			dex
			bpl !-
			lda #0
			sta convoy_sub
			sta convoy_step
			rts

	update:
			lda convoy_sub
			clc
			adc #CONVOY_SPEED_LO
			sta convoy_sub
			lda #CONVOY_SPEED_HI
			adc #0
			sta convoy_step

			ldx #11
		!:
			sec
			lda vans.xpos_l,x
			sbc convoy_step
			sta vans.xpos_l,x
			lda vans.xpos_h,x
			sbc #0
			bpl !no_wrap+
			clc
			adc #$0a
		!no_wrap:
			sta vans.xpos_h,x
			dex
			bpl !-
			jmp !displ+
				
		draw:
		
		!displ:
		
			lda #0
			sta hwsp + 1 //loop on "hw" pseudo sprites
		
			lda #$ff
			sta reverselut
			sta reverselut + 1
			sta reverselut + 2	
	
			//first calculate the hwscroll offset for all the vans (because the gap between vans is a multiple of 8 pixels)
		
			sec
			lda vans.xpos_l
			sbc camera_x + 1
			and #$07
			ora #$d0
			
			sta vanscroll
		
			//erase row
			ldx #39
			lda #32
		!:	sta $0400 + 19 * 40,x
			dex
			bpl !-
		
			lda clock
			alr #%00000100  //and + lsr and carry clear as a result so adc is safe
			adc #VANCHAR	//we flip between the two frames of the animation every 8 frames
			sta van_frame + 1
			
			//the vans are two chars wide. one char is hidden by the left border in 38 columns mode, but we still need to account for the other one
			//so we consider the viewport 41 chars wide instead of 38-40
			lda camera_x + 1
			sec
			sbc #8
			sta p0tmp + 2
			lda camera_x + 2
			sbc #0
			sta p0tmp + 3
			
			ldx #11 //loop on vans
		!:
			lda status,x
			beq !next+
		
			sec
			lda vans.xpos_l,x
			sbc p0tmp + 2
			sta p0tmp 
			lda vans.xpos_h,x
			sbc p0tmp + 3
			
			bpl !skp+
			
			clc
			adc #$0a
			jmp !noov+
			
			//sta p0tmp + 1
		!skp:	
			cmp #$0a
			bcc !noov+
			
			//lda p0tmp + 1
			sbc #$0a
			
		!noov:	
			sta p0tmp + 1
			
			cmp #>320 
			bcc !ondisplay+			
			bne !next+
			lda p0tmp
			cmp #<320
			bcs !next+
		
		!ondisplay:
	hwsp:	ldy #0
			txa
			sta reverselut,y

			
					
	   		lda p0tmp
	   		lsr p0tmp + 1
	   		ror
	   		lsr p0tmp + 1
	   		ror
	   		lsr p0tmp + 1
	   		ror
	   		
	   		sta pseudox,y
	   		inc hwsp + 1
	   		
	   		clc
	   		adc #<[$0400 + 19 * 40 - 1]
	   		sta p0tmp
	   		lda p0tmp + 1
	   		adc #>[$0400 + 19 * 40 - 1]
	   		sta p0tmp + 1
	   		ldy #0
	  van_frame:
	   		lda #VANCHAR
	   		sta (p0tmp),y
	   		iny
	   		ora #1 //this is like adding 1 to Accumulator, because VANCHAR is aligned to 16 bytes.
	   		sta (p0tmp),y
	   		
		!next:
			dex
			bpl !-	
		!done:
			//we have drawn all the vans. Chances are that the char at position (18,39) is "dirty" with the front of the first van on screen
			//that would be under the border, so normally we wouldn't need to worry about that, but it could still trigger collisions with the enemy
			//so let's erase it for good measure
			lda #32
			sta $0400 + 19 * 40 - 1
		
			rts
			
	.const init_list = List()
		.for (var group = 0; group < 4; group ++)
			.for (var i = 0; i < 3; i++)
				.eval init_list.add($0000 + $180 + $280 * group + i * 80)
		
	vanpos_init_l:
	.fill 12,<init_list.get(i)
	vanpos_init_h:
	.fill 12,>init_list.get(i)			
			
	xpos_l:		//pixels
	.fill 12,0
	xpos_h:
	.fill 12,0

	status:
	.fill 12,0
	
	vanscroll:
	.byte $c0
	
	pseudox:
	.fill 3, 0
	
	reverselut:
	.fill 3, $ff

	convoy_sub:  .byte 0
	convoy_step: .byte 0
	
}		


//the enemy bullet-pair is done with two identical sprites. Initially they overlap.
//after a while, they split and move only vertically.
//this means that the bullets share the same horizontal position all through their lifetime
//uses p0tmp + 4, + 5
bullet:
{

	fire:
			//if we are here, we expect that y contains the logical enemy number, and x the sprite number
	
			lda #1
			sta alive
			sta alive + 1
			
			lda #0
			sta xpos_sub
			sta xdir
			sta ydir		
	
			jsr random_
			lda level
			cmp #3
			lda random_.random
			bcc !cadet+
			and #$1f
			bpl !scale_stage+
		!cadet:
			and #$3f
		!scale_stage:
			sta p0tmp + 4
			lsr
			lsr
			lsr
			sta p0tmp + 5
			lda p0tmp + 4
			sec
			sbc p0tmp + 5
			clc
			adc #1
			sta stage

			lda random_.random + 1
			and #$60
			bne !aimed+
			// 1/4 chance: vertical convoy bomb drop (vx = 0, vy = +1 down)
			lda #1
			sta ydir
			bne !set_pos+

		!aimed:
			lda random_.random + 1
			and #$02
			beq !vert_aim+

			lda sprxh
			lsr
			lda sprxl
			ror
			sta p0tmp + 4

			lda sprxh + 5,x
			lsr
			lda sprxl + 5,x
			ror
			cmp p0tmp + 4
			bcc !shoot_right+
			lda #$ff
			bne !set_xdir+
		!shoot_right:
			lda #1
		!set_xdir:
			sta xdir

		!vert_aim:
			lda random_.random + 1
			and #$01
			beq !set_pos+
			lda spry
			cmp spry + 5,x
			bcs !shoot_down+
			lda #$ff
			bne !set_ydir+
		!shoot_down:
			lda #1
		!set_ydir:
			sta ydir

		!set_pos:
			lda enemies.ypos,y
			clc
			adc enemies.ydelta,y
			
			sta ypos
			sta ypos + 1
			
			lda enemies.xpos_l,y
			clc
			adc enemies.xdelta,y
			sta xpos_l
			lda enemies.xpos_h,y
			adc #0
			cmp #$0a
			bcc !+
			sbc #$0a
		!:
			sta xpos_h 
			
			rts		
	

	update:
	{
			lda #[empty_sprite & $3fff] / 64
			sta sprf + 3
			sta sprf + 4	
	

			lda alive
			ora alive + 1
			bne !ok+
			
			rts
			
		!ok:
			
			lda stage
			bne !+
			jmp !stage2+
		!:
			dec stage

			lda level
			cmp #3
			bcs !move_horiz+
			lda enemies.phase_timer
			bne !move_vert+

		!move_horiz:
			lda xdir
			beq !done_stage1+
			bmi !left+

			//goes right
			lda xpos_sub
			clc
			adc bullet_xspeed
			sta xpos_sub
			lda xpos_l
			adc bullet_xspeed + 1
			sta xpos_l
			lda xpos_h
			adc #0
			cmp #$0a
			bcc !skp+
			sbc #$0a
		!skp:
			sta xpos_h
			jmp !disp+
			
		!left:
			lda xpos_sub
			sec
			sbc bullet_xspeed
			sta xpos_sub
			lda xpos_l
			sbc bullet_xspeed + 1
			sta xpos_l
			lda xpos_h
			sbc #0
			bpl !skp+
			adc #$0a
		!skp:	
			sta xpos_h
			jmp !disp+
		
		!move_vert:
			lda ydir
			beq !done_stage1+
			bmi !up+
		//down
			inc ypos
			inc ypos + 1
			lda ypos
			cmp #MAXY - 8
			bcc !done_stage1+
			lda #0
			sta stage
			beq !done_stage1+
		!up:
			dec ypos
			dec ypos + 1
			lda ypos
			cmp #MINY + 8
			bcs !done_stage1+
			lda #0
			sta stage
		!done_stage1:
			jmp !disp+
					
		!stage2:			
			
			lda alive
			beq !skp+
			lda ypos
			sec
			sbc #2
			sta ypos
			cmp #MINY - 8
			bcs !skp+
			lda #0
			sta alive
		!skp:
			lda alive + 1
			beq !skp+
			bmi !skp+ 	//alive + 1 > 127 means the bullet sprite must be used for an explosion	
			lda ypos + 1
			clc
			adc #2
			sta ypos + 1
			cmp #MAXY + 8
			bcc !skp+	
			lda #0
			sta alive + 1
		!skp:
			jmp !disp+	
		
		!disp:
				
			//we need to account for the border.
			lda camera_x + 1
			sec
			sbc #24
			sta p0tmp + 2
			lda camera_x + 2
			sbc #0
			sta p0tmp + 3
	

			ldx #1  //loop on hw spr
		!displayloop:
			lda alive,x
			beq !next+
			
			sec
			lda	xpos_l
			sbc p0tmp + 2 //camera_x + 1
			sta p0tmp 
			lda xpos_h
			sbc p0tmp + 3 //camera_x + 2
			
			bpl !skp+
			
			clc
			adc #$0a
			jmp !noov+
			
			//sta p0tmp + 1
		!skp:	
			cmp #$0a
			bcc !noov+
			
			//lda p0tmp + 1
			sbc #$0a
			
		!noov:	
			sta p0tmp + 1
			
			cmp #>348 // #>336 
			bcc !ondisplay+			
			beq !lc+
		!notondisplay:
			lda #0
			sta alive,x
			jmp !next+
			
		!lc:	
			lda p0tmp
			cmp #<348
			bcc !ondisplay+
			jmp !notondisplay-	
		
			
			!ondisplay:

			lda p0tmp
			sta sprxl + 3,x
			lda p0tmp + 1
			sta sprxh + 3,x 
			
			lda ypos,x
			sta spry + 3,x
			
			lda #$0d
			sta sprc + 3,x
	!next:		
			dex
			bpl !displayloop-	
			
			
			ldx #[bullet_sprites & $3fff] / 64 + 1
			lda alive
			beq !b2+
			lda stage
			beq !small+
			dex
		!small:
			stx sprf + 3	
			
			
		!b2:
			ldx #[bullet_sprites & $3fff] / 64 + 1
			lda alive + 1
			beq !done+
			bmi !exp+
			lda stage
			beq !small+
			
			dex
		!small:
			stx sprf + 4
			jmp !done+
			
		!exp:
			lda #0
			sta sprc + 4
			
			lda explosionframe
			sta sprf + 4
			
			clc
			adc #1
			cmp #[explosion_sprite & $3fff] / 64 + 4
			bcc !ok+
			
			lda #0
			sta alive + 1
			
			lda #[explosion_sprite & $3fff] / 64
			
		!ok:	
			sta explosionframe	
			
		!done:
			rts
	
		}
			
		stage:	// the bullets are joined if stage > 0, otherwise they are moving vertically.
		.byte 0 

		xpos_sub:
		.byte 0
		xpos_l:
		.byte 0
		xpos_h:
		.byte 0
		
		ypos: 
		.byte 0,0
		
		alive:
		.byte 0,0
		
		//0 stationary, 1 goes right, $ff goes left
		xdir:
		.byte 0
		//0 stays level, 1 dives, $ff climbs
		ydir:
		.byte 0
		
		explosionframe:
		.byte [explosion_sprite & $3fff] / 64
}