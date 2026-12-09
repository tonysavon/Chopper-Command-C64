controls:
{

				lda $dc00
				
				jsr readjoy
				lda #$00
				rol
				sta fire
				
				//first check y
				
				cpy #0
				beq !horizontal+
				cpy #$ff
				beq !goesup+
		//goes down
				
				ldy ypos
				cpy #MAXY
				bcs !horizontal+
				iny 	
				sty ypos
				jmp !horizontal+ 
			!goesup:
			
				ldy ypos
				cpy #MINY
				beq !horizontal+
				dey
				sty ypos
				
		!horizontal:		
				
				cpx #0
				beq !coast+

				lda #0
				cpx #1
				beq !face+
				lda #1
			!face:
				cmp facing
				beq !checkspeed+
				sta facing
				ldy #4
				sty flipclock
			!checkspeed:
				lda speed
				ora speed + 1
				beq !accelerate+
				lda speed_sign
				cmp facing
				beq !accelerate+

				// Face the new direction now, then brake through the remaining drift.
				lda #TURN_BRAKE
				bne !brake+

			!coast:
				lda #DECELERATION
			!brake:
				sta p0tmp
				sec
				lda speed
				sbc p0tmp
				sta speed
				lda speed + 1
				sbc #0
				sta speed + 1
				bcs !updatex+
				lda #0
				sta speed
				sta speed + 1
				rts

			!accelerate:
				lda facing
				sta speed_sign
				clc
				lda speed
				adc #ACCELERATION
				sta speed
				lda speed + 1
				adc #0
				cmp #MAXSPEED
				bcc !store+
				lda #0
				sta speed
				lda #MAXSPEED
			!store:
				sta speed + 1

		!updatex:
				lda speed_sign
				bne !left+
				
				clc
				lda xpos
				adc speed
				sta xpos
				lda xpos + 1
				adc speed + 1
				sta xpos + 1
				lda xpos + 2
				adc #0
				sta xpos + 2
				// Wrap player and camera together to preserve their relative position.
				cmp #$0a
				bcc !done+
				sbc #$0a
				sta xpos + 2
				sec
				lda camera_x + 2
				sbc #$0a
				sta camera_x + 2
			!done:
				rts

		!left:
				sec
				lda xpos
				sbc speed
				sta xpos
				lda xpos + 1
				sbc speed + 1
				sta xpos + 1
				lda xpos + 2
				sbc #0
				sta xpos + 2
						
				bcs !done+
				adc #$0a
				sta xpos + 2
				clc
				lda camera_x + 2
				adc #$0a
				sta camera_x + 2
			!done:
				rts

		fire_weapon:
				lda fire
				bne !done+
				jmp beam.fire
			!done:
				rts

fire:
.byte 0
}
			

readjoy:
{
		
		djrrb:	ldy #0        
				ldx #0       
				lsr           
				bcs djr0      
				dey          
		djr0:	lsr           
				bcs djr1      
				iny           
		djr1:	lsr           
				bcs djr2      
				dex           
		djr2:	lsr           
				bcs djr3      
				inx           
		djr3:	lsr           
				rts
}					